function run_p23b(root)
inv=jsondecode(fileread(fullfile(root,'reference','inventory.json')));
ref=jsondecode(fileread(fullfile(root,'reference','nominal.json')));
cycle=jsondecode(fileread(fullfile(root,'reference','p2.1_nominal.json')));
cases=readtable(fullfile(root,'reference','native_target_cases.csv'),'TextType','string');
id=strrep(char(java.util.UUID.randomUUID),'-','_');
folder=fullfile(root,'results',['run_' id]);mkdir(folder);
diary(fullfile(folder,'console.txt')); cleanup=onCleanup(@()diary('off')); %#ok<NASGU>
results=table();
try
    for kind=["condenser","evaporator"]
        ix=find(cases.name==kind); nom=cases(ix(cases.case_id(ix)==kind+"_041"),:);
        assert(height(nom)==1,'Missing nominal case');
        m=char("HP_"+kind+"_"+string(id(1:8)));
        try
            build(m,inv,ref.(char(kind)),cycle,kind);
            apply_case(m,nom,1e-5,0,false,kind,cycle);
            save_system(m,fullfile(folder,[m '.slx']));open_system(m);
        catch e
            write_text(fullfile(folder,char(kind+"_build_error.txt")),getReport(e,'extended','hyperlinks','off'));
            fprintf(2,'%s build ERROR: %s\n',kind,e.message);
            if bdIsLoaded(m)
                try,save_system(m,fullfile(folder,[m '_INCOMPLETE.slx']));catch,end
            end
            continue
        end
        plan=table();
        % Same physical design, two regularization levels for all ten cases.
        for q=[1e-4 1e-5]
            for k=ix'
                plan=[plan;task(k,q,0,false,"refinement")]; %#ok<AGROW>
            end
        end
        k=ix(cases.case_id(ix)==kind+"_041");
        plan=[plan;task(k,1e-2,0,false,"default_probe");task(k,1e-5,0,true,"solver_tight")];
        for ds=[-5,5],plan=[plan;task(k,1e-5,ds,false,"sink_probe")];end %#ok<AGROW>
        for j=1:height(plan)
            t=plan(j,:); a=cases(t.case_index,:);
            fprintf('%s %s q=%.0e sink offset=%g K\n',a.case_id,t.stage,t.q_rev,t.sink_delta_K);
            try
                apply_case(m,a,t.q_rev,t.sink_delta_K,t.tight,kind,cycle);
                s=sim(m,'ReturnWorkspaceOutputs','on');
                save(fullfile(folder,sprintf('%s_%02d_raw.mat',kind,j)),'s','-v7.3');
                row=assess(s,a,kind);
            catch e
                row=empty_row(a);row.status="ERROR";row.message=string(e.message);
                write_text(fullfile(folder,sprintf('%s_%02d_error.txt',kind,j)),getReport(e,'extended','hyperlinks','off'));
            end
            results=[results;[t,row]]; %#ok<AGROW>
            writetable(results,fullfile(folder,'qualification.csv'));
            fprintf('  %s Qr=%.2f W Qw=%.2f W ref error=%.2f%% %s\n',row.status,row.Qr_W,row.Qw_W,row.Q_error_pct,row.message);
        end
        apply_case(m,nom,1e-5,0,false,kind,cycle);save_system(m);
    end
catch e
    write_text(fullfile(folder,'experiment_error.txt'),getReport(e,'extended','hyperlinks','off'));
end
g=table();
if ~isempty(results)
    try
        g=convergence(results,cases);
        writetable(g,fullfile(folder,'convergence.csv'));
        plot_results(results,cases,folder);
    catch e
        write_text(fullfile(folder,'review_error.txt'),getReport(e,'extended','hyperlinks','off'));
    end
end
% Off-design reference comparisons are diagnostic, not used to fit the block.
qualified=height(g)==height(cases)&&all(g.native_gate);
summary=struct('matlab',version,'expected_runs',28,'attempted',height(results),'expected_cases',height(cases),...
    'native_consistency_and_convergence',qualified,'note','Host review required; off-design constant-UA comparisons diagnostic only, not hardware validation.');
write_text(fullfile(folder,'summary.json'),jsonencode(summary,'PrettyPrint',true));
diary off;zip([folder '.zip'],folder);fprintf('Upload evidence: %s.zip\n',folder);
end
function t=task(k,q,d,tight,stage)
t=table(k,q,d,tight,stage,'VariableNames',{'case_index','q_rev','sink_delta_K','tight','stage'});
end
function build(m,inv,nom,cycle,kind)
load_system('simulink');for s={'fl_lib','nesl_utility','SimscapeFluids_lib'},load_system(s{1});end
new_system(m);set_param(m,'Solver','ode15s','RelTol','1e-6','AbsTol','1e-8','MaxStep','0.5','StopTime','300','ReturnWorkspaceOutputs','on');
x=nom.inputs; phaseState=cycle.states(4);
addnative(m,inv,'System-Level Condenser Evaporator (2P-TL)','HX',[470 215 590 355]);
b=[m '/HX'];
if kind=="condenser", mode='Condenser';else,mode='Evaporator';end
set_param(b,'flow_arrangement','fluids.heat_exchangers.enum.SystemLevelFlowArrangement2PTL.Counter',...
    'wall_thermal_mass','false','operating_condition_2P',['fluids.heat_exchangers.enum.SystemLevelOperatingCondition2PTL.' mode],...
    'mdot_nominal_2P',num(x.mr),'mdot_nominal_2P_unit','kg/s','p_in_nominal_2P',num(x.p),'p_in_nominal_2P_unit','Pa',...
    'delta_p_nominal_2P','100','delta_p_nominal_2P_unit','Pa',...
    'mdot_nominal_TL',num(x.mw),'mdot_nominal_TL_unit','kg/s','p_in_nominal_TL','200000','p_in_nominal_TL_unit','Pa',...
    'delta_p_nominal_TL','100','delta_p_nominal_TL_unit','Pa','T_in_nominal_TL',num(x.tw),'T_in_nominal_TL_unit','K',...
    'Q_nominal',num(nom.target_Q_W),'Q_nominal_unit','W','capacity_spec_2P','fluids.heat_exchangers.enum.SystemLevelCapacitySpec.HeatTransfer');
if kind=="condenser"
    set_param(b,'inlet_spec_2P','fluids.heat_exchangers.enum.SystemLevelInletSpec2P.Temperature',...
        'T_in_nominal_2P',num(cycle.states(2).T_C+273.15),'T_in_nominal_2P_unit','K');
else
    set_param(b,'inlet_spec_2P','fluids.heat_exchangers.enum.SystemLevelInletSpec2P.Quality','x_in_nominal_2P',num(phaseState.quality));
end
% Inlet reservoir -> instrument -> HX -> instrument -> flow source -> sink.
% Both independent circuits are pressure anchored at inlet; the flow source
% downstream restores the pressure after the exchanger, outside the energy boundary.
for k=1:2
    if k==1,dom='2P';prefix='R';y=100;hxIn=P(m,'HX','LConn',1);hxOut=P(m,'HX','LConn',2);
        sensor='Pressure, Temperature & Internal Energy Sensor (2P)';
    else,dom='TL';prefix='W';y=440;hxIn=P(m,'HX','RConn',2);hxOut=P(m,'HX','RConn',1);
        sensor='Pressure & Temperature Sensor (TL)';
    end
    addnative(m,inv,['Reservoir (' dom ')'],[prefix 'Inlet'],[40 y 90 y+50]);
    addnative(m,inv,['Flow Rate Sensor (' dom ')'],[prefix 'InFlow'],[230 y 290 y+50]);
    addnative(m,inv,['Flow Rate Sensor (' dom ')'],[prefix 'OutFlow'],[680 y 740 y+50]);
    addnative(m,inv,['Flow Rate Source (' dom ')'],[prefix 'FlowSource'],[800 y 860 y+50]);
    addnative(m,inv,['Reservoir (' dom ')'],[prefix 'Sink'],[940 y 990 y+50]);
    b=[m '/' prefix 'FlowSource'];
    set_param(b,'source_type','foundation.enum.constant_controlled.constant','flow_type','foundation.enum.mass_volumetric_flow.mass',...
        'mass_flow_unit','kg/s','power_spec','foundation.enum.power_spec.isentropic');
    for j={['Inlet'],['Sink']}
        b=[m '/' prefix j{1}];
        if k==1,set_param(b,'pressure_spec','foundation.enum.ReservoirPressureSpec2P.Specified');
        else,set_param(b,'pressure_spec','foundation.enum.pressure_spec.specified');end
        set_param(b,'reservoir_pressure_unit','Pa','reservoir_temperature_unit','K');
    end
    for j={'InFlow','OutFlow'}
        set_param([m '/' prefix j{1}],'mass_flow_measure','true','volumetric_flow_measure','false','energy_flow_measure','true');
    end
    wire(m,P(m,[prefix 'Inlet'],'LConn',1),P(m,[prefix 'InFlow'],'LConn',1));
    wire(m,P(m,[prefix 'InFlow'],'RConn',1),hxIn);
    wire(m,hxOut,P(m,[prefix 'OutFlow'],'LConn',1));
    wire(m,P(m,[prefix 'OutFlow'],'RConn',1),P(m,[prefix 'FlowSource'],'LConn',1));
    wire(m,P(m,[prefix 'FlowSource'],'RConn',1),P(m,[prefix 'Sink'],'LConn',1));
    for n=1:2
        if n==1,tag='in';node=hxIn;xx=320;else,tag='out';node=hxOut;xx=610;end
        pName=[prefix '_' tag '_P'];tName=[prefix '_' tag '_T'];
        addnative(m,inv,sensor,pName,[xx y+70 xx+45 y+105]);
        addnative(m,inv,sensor,tName,[xx y+120 xx+45 y+155]);
        set_param([m '/' tName],'pressure','false','temperature','true');
        wire(m,node,P(m,pName,'LConn',1));wire(m,node,P(m,tName,'LConn',1));
        sig(m,inv,pName,1,[lower(prefix) '_p_' tag],'Pa',8*(k-1)+2*n-1);
        sig(m,inv,tName,1,[lower(prefix) '_T_' tag],'K',8*(k-1)+2*n);
        if n==1,flow=[prefix 'InFlow'];else,flow=[prefix 'OutFlow'];end
        sig(m,inv,flow,2,[lower(prefix) '_m_' tag],'kg/s',8*(k-1)+4+2*n-1);
        sig(m,inv,flow,3,[lower(prefix) '_phi_' tag],'W',8*(k-1)+4+2*n);
    end
end
addnative(m,inv,'Two-Phase Fluid Predefined Properties (2P)','R134a',[120 20 180 65]);
set_param([m '/R134a'],'fluid','fluids.two_phase_fluid.utilities.enum.Fluid.R134a');
addnative(m,inv,'Thermal Liquid Settings (TL)','Water',[110 350 170 395]);
wire(m,P(m,'RInlet','LConn',1),P(m,'R134a','RConn',1));
wire(m,P(m,'WInlet','LConn',1),P(m,'Water','RConn',1));
% HX couples the two physical domains, so a single Solver Configuration
% belongs to the topologically connected physical network.
addnative(m,inv,'Solver Configuration','Solver',[25 185 85 225]);
wire(m,P(m,'RInlet','LConn',1),P(m,'Solver','RConn',1));
end
function apply_case(m,a,q,ds,tight,kind,cycle)
set_param([m '/R134a'],'q_rev',num(q),'q_rev_unit','Pa');
set_param([m '/RInlet'],'reservoir_pressure',num(a.p));
set_param([m '/RSink'],'reservoir_pressure',num(a.p),'energy_spec','foundation.enum.ReservoirEnergySpec2P.Temperature',...
    'reservoir_temperature',num(320+ds));
if kind=="condenser"
    set_param([m '/RInlet'],'energy_spec','foundation.enum.ReservoirEnergySpec2P.Temperature',...
        'reservoir_temperature',num(cycle.states(2).T_C+273.15));
else
    set_param([m '/RInlet'],'energy_spec','foundation.enum.ReservoirEnergySpec2P.Quality','reservoir_quality',num(cycle.states(4).quality));
end
set_param([m '/WInlet'],'reservoir_pressure','200000','reservoir_temperature',num(a.tw));
set_param([m '/WSink'],'reservoir_pressure','200000','reservoir_temperature',num(298.15+ds));
set_param([m '/RFlowSource'],'mass_flow',num(a.mr));set_param([m '/WFlowSource'],'mass_flow',num(a.mw));
if tight,set_param(m,'RelTol','1e-8','AbsTol','1e-10','MaxStep','0.1');
else,set_param(m,'RelTol','1e-6','AbsTol','1e-8','MaxStep','0.5');end
end
function row=assess(s,a,kind)
row=empty_row(a); names=signals(); stable=true;
for j=1:numel(names)
    n=names{j};ts=s.get(n);t=ts.Time(:);v=ts.Data(:);
    assert(numel(t)==numel(v)&&all(isfinite(t))&&all(isfinite(v)),['Invalid signal ' n]);
    sel=t>=240;assert(nnz(sel)>2&&t(end)>=299.99,['Incomplete time series ' n]);
    x=v(sel);row.(n)=mean(x);
    stable=stable&&(max(x)-min(x)<=max(1e-6,0.001*max(abs(mean(x)),1e-3)));
end
if kind=="condenser",sgn=1;else,sgn=-1;end
row.Qr_W=sgn*(row.r_phi_in-row.r_phi_out);
row.Qw_W=sgn*(row.w_phi_out-row.w_phi_in);
row.balance_W=row.Qr_W-row.Qw_W;
row.dp_r_Pa=row.r_p_in-row.r_p_out;row.dp_w_Pa=row.w_p_in-row.w_p_out;
row.Q_error_pct=100*(row.Qr_W/a.Q_W-1);
row.Tw_error_K=row.w_T_out-a.T_w_out_K;
row.Tr_error_K=row.r_T_out-a.T_r_out_K;
row.h_r_out_flux_Jkg=row.r_phi_out/row.r_m_out;
row.delta_h_r_Jkg=(row.r_phi_out-row.r_phi_in)/row.r_m_in;
row.terminal_pinch_K=min(sgn*[row.r_T_in-row.w_T_out,row.r_T_out-row.w_T_in]);
row.steady=stable;
row.reference_match=abs(row.Q_error_pct)<=5&&abs(row.Tw_error_K)<=1&&abs(row.Tr_error_K)<=2;
basic=[stable,row.Qr_W>0,row.Qw_W>0,row.r_m_in>0,row.r_m_out>0,row.w_m_in>0,row.w_m_out>0,...
    abs(row.balance_W)<=max(5,0.005*max(row.Qr_W,row.Qw_W)),...
    abs(row.r_m_out-row.r_m_in)<=max(1e-6,.001*a.mr),abs(row.w_m_out-row.w_m_in)<=max(1e-6,.001*a.mw),...
    abs(row.r_m_in/a.mr-1)<=.001,abs(row.w_m_in/a.mw-1)<=.001,...
    abs(row.r_p_in/a.p-1)<=.005,abs(row.w_p_in/200000-1)<=.005,...
    abs(row.w_T_in-a.tw)<=1,row.dp_r_Pa>=0,row.dp_w_Pa>=0,row.terminal_pinch_K>0];
labels=["steady","positive Qr","positive Qw","positive R inlet","positive R outlet","positive W inlet","positive W outlet",...
    "energy closure","R mass closure","W mass closure","R flow","W flow","R inlet pressure","W inlet pressure","W inlet T","R pressure loss sign","W pressure loss sign","terminal pinch"];
if endsWith(a.case_id,"_041")
    basic=[basic,abs(row.Q_error_pct)<=2,abs(row.Qw_W/a.Q_W-1)<=.02,abs(row.Tw_error_K)<=1,...
        abs(row.dp_r_Pa-100)<=max(5,.05*100),abs(row.dp_w_Pa-100)<=max(5,.05*100)];
    labels=[labels,"nominal Qr","nominal Qw","nominal water T","nominal R dp","nominal W dp"];
end
if all(basic),row.status="PASS";row.message="native consistency passed";
else,row.status="FAIL";row.message=strjoin(labels(~basic),"; ");end
end
function names=signals()
names={'r_p_in','r_T_in','r_p_out','r_T_out','r_m_in','r_phi_in','r_m_out','r_phi_out',...
    'w_p_in','w_T_in','w_p_out','w_T_out','w_m_in','w_phi_in','w_m_out','w_phi_out'};
end
function row=empty_row(a)
row=table(a.case_id,a.name,a.Q_W,"NOT_RUN","",'VariableNames',{'case_id','name','Q_reference_W','status','message'});
names=[signals(),{'Qr_W','Qw_W','balance_W','dp_r_Pa','dp_w_Pa','Q_error_pct','Tw_error_K','Tr_error_K',...
    'h_r_out_flux_Jkg','delta_h_r_Jkg','terminal_pinch_K'}];
for n=names,row.(n{1})=NaN;end
row.steady=false;row.reference_match=false;
end
function g=convergence(r,cases)
g=table();
for k=1:height(cases)
    x=r(r.case_index==k,:);
    a=x(x.stage=="refinement"&x.q_rev==1e-4,:);
    b=x(x.stage=="refinement"&x.q_rev==1e-5,:);
    compare=close_enough(a,b);
    fine=height(b)==1&&b.status=="PASS";
    nominal=endsWith(cases.case_id(k),"_041");
    tight=true;sink=true;default_observed=true;
    if nominal
        c=x(x.stage=="solver_tight",:);tight=close_enough(b,c)&&height(c)==1&&c.status=="PASS";
        d=x(x.stage=="sink_probe",:);sink=height(d)==2;
        for i=1:height(d),sink=sink&&close_enough(b,d(i,:))&&d.status(i)=="PASS";end
        e=x(x.stage=="default_probe",:);default_observed=height(e)==1&&e.status~="ERROR";
    end
    refMatch=height(b)==1&&b.reference_match;
    native_gate=compare&&fine&&tight&&sink&&default_observed;
    row=table(cases.case_id(k),nominal,compare,fine,tight,sink,default_observed,refMatch,native_gate,...
        'VariableNames',{'case_id','nominal','smoothing_convergence','finest_native_consistency','solver_refinement','sink_independence','default_observed','reference_match','native_gate'});
    g=[g;row]; %#ok<AGROW>
end
end
function y=close_enough(a,b)
y=false;if height(a)~=1||height(b)~=1||a.status=="ERROR"||b.status=="ERROR",return,end
d=[abs(a.r_T_in-b.r_T_in),abs(a.r_T_out-b.r_T_out),abs(a.w_T_in-b.w_T_in),abs(a.w_T_out-b.w_T_out)];
q=[abs(a.Qr_W/b.Qr_W-1),abs(a.Qw_W/b.Qw_W-1)];
y=all(isfinite([d,q]))&&all(d<=.1)&&all(q<=.005);
end
function plot_results(r,cases,folder)
f=figure('Visible','off','Color','w','Position',[100 100 1100 650]);tiledlayout(2,1);
for kind=["condenser","evaporator"]
    nexttile;x=r(r.name==kind&r.stage=="refinement"&r.q_rev==1e-5,:);
    bar([x.Q_reference_W,x.Qr_W,x.Qw_W]/1000);grid on;
    xticklabels(x.case_id);xtickangle(20);ylabel('Duty (kW)');title(kind);
    legend('Fixed-UA reference','Native refrigerant','Native water','Location','best');
end
exportgraphics(f,fullfile(folder,'comparison.png'),'Resolution',180);close(f);
end
function addnative(m,inv,name,dest,pos)
idx=find(strcmp({inv.blocks.name},name));assert(isscalar(idx),['Inventory missing or ambiguous: ' name]);
add_block(inv.blocks(idx).path,[m '/' dest],'Position',pos);
end
function h=P(m,b,g,i)
p=get_param([m '/' b],'PortHandles');h=p.(g);assert(numel(h)>=i,['Port mismatch: ' b ' ' g]);h=h(i);
end
function wire(m,a,b)
add_line(m,a,b,'autorouting','on');
end
function sig(m,inv,from,idx,var,unit,n)
y=20+42*(n-1);cv=['PS_' var];tw=['Log_' var];
addnative(m,inv,'PS-Simulink Converter',cv,[1110 y 1160 y+30]);
set_param([m '/' cv],'Unit',unit);
add_block('simulink/Sinks/To Workspace',[m '/' tw],'VariableName',var,'SaveFormat','Timeseries','Position',[1230 y 1350 y+30]);
wire(m,P(m,from,'RConn',idx),P(m,cv,'LConn',1));wire(m,P(m,cv,'Outport',1),P(m,tw,'Inport',1));
end
function s=num(x),s=sprintf('%.16g',x);end
function write_text(file,s)
fid=fopen(file,'w');assert(fid>=0,['Cannot write ' file]);clean=onCleanup(@()fclose(fid)); %#ok<NASGU>
fprintf(fid,'%s',char(s));
end
