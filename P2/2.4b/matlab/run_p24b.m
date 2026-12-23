function run_p24b(root)
ref=fullfile(root,'reference');nom=jsondecode(fileread(fullfile(ref,'valve_nominal.json')));
inv=jsondecode(fileread(fullfile(ref,'inventory.json')));
cases=readtable(fullfile(ref,'native_plan.csv'),'TextType','string');
id=strrep(char(java.util.UUID.randomUUID),'-','_');folder=fullfile(root,'results',['run_' id]);mkdir(folder);
m=['HP_Valve_' id(1:8)];diary(fullfile(folder,'console.txt'));clean=onCleanup(@()diary('off')); %#ok<NASGU>
r=table();checks=table();
try
    build(m,inv);apply_case(m,cases(1,:),nom);
    save_system(m,fullfile(folder,[m '.slx']));open_system(m);
    for k=1:height(cases)
        a=cases(k,:);cid=char(a.case_id);
        try
            apply_case(m,a,nom);s=sim(m,'ReturnWorkspaceOutputs','on');
            save(fullfile(folder,[cid '_raw.mat']),'s','-v7.3');
            row=assess(s,a);
        catch e
            row=empty_row(a);row.status="ERROR";row.message=string(e.message);
            write_text(fullfile(folder,[cid '_error.txt']),getReport(e,'extended','hyperlinks','off'));
        end
        r=[r;row]; %#ok<AGROW>
        writetable(r,fullfile(folder,'qualification.csv'));
        fprintf('%s %s %s flow=%.6f kg/s residual=%.5f W %s\n',cid,a.stage,row.status,row.mdot_in,row.energy_residual_W,row.message);
    end
    apply_case(m,cases(1,:),nom);save_system(m);
    for k=13:18
        base=1;if k==14||k==16,base=9;end
        y=r(base,:);x=r(k,:);
        ok=y.status=="PASS"&&x.status=="PASS"&&abs(y.mdot_in-x.mdot_in)<=max(1e-6,.005*abs(y.mdot_in))&&abs(y.T_out-x.T_out)<=.1&&abs(y.delta_h_Jkg-x.delta_h_Jkg)<=100;
        checks=[checks;table(y.case_id,x.case_id,cases.stage(k),ok,'VariableNames',{'baseline','comparison','stage','converged'})]; %#ok<AGROW>
    end
    % Verify area monotonicity and pressure-driven behavior; near zero handled independently.
    area_ok=r.mdot_in(2)<r.mdot_in(1)&&r.mdot_in(1)<r.mdot_in(3);
    ids=[4 1 5 6 7 8 9 10];pressure_ok=all(diff(r.mdot_in(ids))<=1e-6);
    checks=[checks;table("case_01","area trio","area monotonicity",area_ok,'VariableNames',checks.Properties.VariableNames);table("case_04","case_10","pressure monotonicity",pressure_ok,'VariableNames',checks.Properties.VariableNames)];
    writetable(checks,fullfile(folder,'convergence.csv'));
    f=figure('Visible','off','Color','w');hold on;grid on;
    plot(cases.pressure_ratio(ids),r.mdot_in(ids),'o-','DisplayName','Native');
    plot(cases.pressure_ratio(ids),cases.Bernoulli_mass_kg_s(ids),'--','DisplayName','Bernoulli reference');
    plot(cases.pressure_ratio(ids),cases.HEM_mass_kg_s(ids),':','DisplayName','HEM comparator');
    xlabel('Downstream/upstream pressure');ylabel('Mass flow (kg/s)');legend('Location','best');exportgraphics(f,fullfile(folder,'flow_comparison.png'));close(f);
catch e
    write_text(fullfile(folder,'runner_error.txt'),getReport(e,'extended','hyperlinks','off'));
    fprintf(2,'Runner error: %s\n',e.message);
    if bdIsLoaded(m),try,save_system(m,fullfile(folder,[m '_incomplete.slx']));catch,end,end
end
np=0;if ~isempty(r),np=sum(r.status=="PASS");end
qualified=height(r)==18&&np==18&&height(checks)==8&&all(checks.converged);
summary=struct('matlab',version,'expected',18,'attempted',height(r),'passed',np,'checks_pass',height(checks)==8&&all(checks.converged),'qualified',qualified,'note','Forward pressure-driven native Bernoulli restriction numerical qualification only; no manufacturer data, no dynamic valve actuator or TXV claim.');
write_text(fullfile(folder,'summary.json'),jsonencode(summary,'PrettyPrint',true));disp(summary);
diary off;zip([folder '.zip'],folder);fprintf('Upload evidence: %s.zip\n',folder);
end
function build(m,inv)
load_system('simulink');for s={'fl_lib','nesl_utility','SimscapeFluids_lib'},load_system(s{1});end
new_system(m);set_param(m,'Solver','ode15s','RelTol','1e-6','AbsTol','1e-8','StopTime','2','MaxStep','0.05','ReturnWorkspaceOutputs','on');
addnative(m,inv,'Reservoir (2P)','Supply',[65 225 115 275]);
addnative(m,inv,'Flow Rate Sensor (2P)','InletFlow',[220 225 280 275]);
addnative(m,inv,'Local Restriction (2P)','Valve',[410 215 510 285]);
addnative(m,inv,'Flow Rate Sensor (2P)','OutletFlow',[625 225 685 275]);
addnative(m,inv,'Reservoir (2P)','Sink',[810 225 860 275]);
addnative(m,inv,'Two-Phase Fluid Predefined Properties (2P)','R134a',[65 90 125 145]);
addnative(m,inv,'Solver Configuration','Solver',[65 340 125 385]);
b=[m '/Valve'];set_param(b,'restriction_type','foundation.enum.restriction_type.variable','pressure_loss_model','foundation.enum.RestrictionPressureLossModel.Bernoulli','Cd','0.64','area','0.01','area_unit','m^2','min_area','1e-10','min_area_unit','m^2','max_area','0.005','max_area_unit','m^2');
assert(endsWith(get_param(b,'restriction_type'),'.variable')&&endsWith(get_param(b,'pressure_loss_model'),'.Bernoulli'));
set_param([m '/R134a'],'fluid','fluids.two_phase_fluid.utilities.enum.Fluid.R134a','q_rev_unit','Pa');
for n={'Supply','Sink'}
 set_param([m '/' n{1}],'pressure_spec','foundation.enum.ReservoirPressureSpec2P.Specified','energy_spec','foundation.enum.ReservoirEnergySpec2P.Temperature','reservoir_pressure_unit','Pa','reservoir_temperature_unit','K');
end
for n={'InletFlow','OutletFlow'}
 set_param([m '/' n{1}],'mass_flow_measure','true','energy_flow_measure','true','volumetric_flow_measure','false');
end
wire(m,P(m,'Supply','LConn',1),P(m,'InletFlow','LConn',1));
wire(m,P(m,'InletFlow','RConn',1),P(m,'Valve','LConn',1));
wire(m,P(m,'Valve','RConn',1),P(m,'OutletFlow','LConn',1));
wire(m,P(m,'OutletFlow','RConn',1),P(m,'Sink','LConn',1));
wire(m,P(m,'Supply','LConn',1),P(m,'R134a','RConn',1));wire(m,P(m,'Supply','LConn',1),P(m,'Solver','RConn',1));
add_block('simulink/Sources/Constant',[m '/Area'],'Value','1e-6','Position',[200 370 250 400]);
addnative(m,inv,'Simulink-PS Converter','Area_to_PS',[300 370 350 400]);
set_param([m '/Area_to_PS'],'Unit','m^2','FilteringAndDerivatives','zero');
wire(m,P(m,'Area','Outport',1),P(m,'Area_to_PS','Inport',1));
wire(m,P(m,'Area_to_PS','RConn',1),P(m,'Valve','LConn',2));
for side=1:2
 if side==1,node=P(m,'Valve','LConn',1);prefix='In';xx=300;else,node=P(m,'Valve','RConn',1);prefix='Out';xx=530;end
 typ='Pressure, Temperature & Internal Energy Sensor (2P)';
 addnative(m,inv,typ,[prefix 'Pressure'],[xx 65 xx+50 110]);
 addnative(m,inv,typ,[prefix 'Temperature'],[xx 135 xx+50 180]);
 set_param([m '/' prefix 'Temperature'],'pressure','false','temperature','true','internal_energy','false');
 addnative(m,inv,'Thermodynamic Properties Sensor (2P)',[prefix 'Enthalpy'],[xx 420 xx+50 460]);
 set_param([m '/' prefix 'Enthalpy'],'density','false','enthalpy','true');
 for tag={'Pressure','Temperature','Enthalpy'},wire(m,node,P(m,[prefix tag{1}],'LConn',1));end
end
sig(m,inv,'InletFlow',2,'mdot_in','kg/s',1);sig(m,inv,'InletFlow',3,'phi_in','W',2);
sig(m,inv,'OutletFlow',2,'mdot_out','kg/s',3);sig(m,inv,'OutletFlow',3,'phi_out','W',4);
sig(m,inv,'InPressure',1,'p_in','Pa',5);sig(m,inv,'OutPressure',1,'p_out','Pa',6);
sig(m,inv,'InTemperature',1,'T_in','K',7);sig(m,inv,'OutTemperature',1,'T_out','K',8);
sig(m,inv,'InEnthalpy',1,'h_in','J/kg',9);sig(m,inv,'OutEnthalpy',1,'h_out','J/kg',10);
end
function apply_case(m,a,nom)
set_param([m '/Supply'],'reservoir_pressure',num(a.p_in_Pa),'reservoir_temperature',num(a.T_in_K));
sink=a.sink_K;if abs(a.pressure_ratio-1)<1e-10,sink=a.T_in_K;end
set_param([m '/Sink'],'reservoir_pressure',num(a.p_out_Pa),'reservoir_temperature',num(sink));
set_param([m '/Area'],'Value',num(nom.effective_area_Bernoulli_m2*a.area_scale/.64));
set_param([m '/R134a'],'q_rev',num(a.q_rev));
if a.tight,set_param(m,'RelTol','1e-8','AbsTol','1e-10','MaxStep','0.01');else,set_param(m,'RelTol','1e-6','AbsTol','1e-8','MaxStep','0.05');end
end
function row=assess(s,a)
row=empty_row(a);stable=true;
for n=signals()
 name=n{1};ts=s.get(name);t=ts.Time(:);v=ts.Data(:);
 assert(numel(t)==numel(v)&&all(isfinite(v))&&all(isfinite(t)),['Invalid ' name]);
 sel=t>=1.5;assert(nnz(sel)>=2&&t(end)>=1.999,['Incomplete ' name]);
 x=v(sel);row.(name)=mean(x);stable=stable&&(max(x)-min(x)<=max(1e-6,.001*max(abs(mean(x)),1e-3)));
end
row.energy_residual_W=row.phi_out-row.phi_in;row.mass_residual_kg_s=row.mdot_out-row.mdot_in;
row.delta_h_Jkg=row.h_out-row.h_in;row.T_error_K=row.T_out-a.T_out_K;row.steady=stable;
basic=[stable,abs(row.p_in-a.p_in_Pa)<=.005*a.p_in_Pa,abs(row.p_out-a.p_out_Pa)<=.005*a.p_out_Pa,abs(row.T_in-a.T_in_K)<=1,...
 abs(row.mass_residual_kg_s)<=max(1e-6,.001*abs(row.mdot_in)),abs(row.energy_residual_W)<=max(1,.001*max(abs([row.phi_in row.phi_out])))];
labels=["steady","inlet pressure","outlet pressure","inlet temperature","mass closure","energy closure"];
if abs(a.pressure_ratio-1)<1e-10
 basic=[basic,abs(row.mdot_in)<=1e-5,abs(row.mdot_out)<=1e-5];labels=[labels,"zero inlet flow","zero outlet flow"];
else
 row.flow_error_pct=100*(row.mdot_in/a.Bernoulli_mass_kg_s-1);row.flux_delta_h_Jkg=row.energy_residual_W/row.mdot_in;
 threshold=5;if abs(a.subcool_K-3)<1e-10&&abs(a.area_scale-1)<1e-10&&abs(a.pressure_ratio-.30948416003374385)<1e-8,threshold=2;end
 basic=[basic,row.mdot_in>0,row.mdot_out>0,abs(row.flow_error_pct)<=threshold,abs(row.delta_h_Jkg)<=500,abs(row.flux_delta_h_Jkg)<=500,abs(row.T_error_K)<=1];
 labels=[labels,"forward inlet","forward outlet","Bernoulli flow agreement","sensor isenthalpy","flux isenthalpy","outlet temperature"];
end
if all(basic),row.status="PASS";row.message="all fixed checks passed";else,row.status="FAIL";row.message=strjoin(labels(~basic),"; ");end
end
function n=signals(),n={'mdot_in','mdot_out','phi_in','phi_out','p_in','p_out','T_in','T_out','h_in','h_out'};end
function row=empty_row(a)
row=table(a.case_id,a.stage,a.pressure_ratio,a.area_scale,a.Bernoulli_mass_kg_s,a.HEM_mass_kg_s,"NOT_RUN","",'VariableNames',{'case_id','stage','pressure_ratio','area_scale','Bernoulli_reference','HEM_reference','status','message'});
for n=[signals(),{'energy_residual_W','mass_residual_kg_s','delta_h_Jkg','flux_delta_h_Jkg','T_error_K','flow_error_pct'}],row.(n{1})=NaN;end
row.steady=false;
end
function addnative(m,inv,name,dest,pos)
idx=find(strcmp({inv.blocks.name},name));
assert(isscalar(idx),['Inventory missing or ambiguous: ' name]);
add_block(inv.blocks(idx).path,[m '/' dest],'Position',pos);
end
function h=P(m,b,g,i)
p=get_param([m '/' b],'PortHandles');h=p.(g);
assert(numel(h)>=i,['Port mismatch: ' b ' ' g]);h=h(i);
end
function wire(m,a,b)
add_line(m,a,b,'autorouting','on');
end
function sig(m,inv,from,idx,var,unit,n)
y=40+52*(n-1); cv=['PS_' var]; tw=['Log_' var];
addnative(m,inv,'PS-Simulink Converter',cv,[950 y 1000 y+35]);
set_param([m '/' cv],'Unit',unit);
add_block('simulink/Sinks/To Workspace',[m '/' tw],...
    'VariableName',var,'SaveFormat','Timeseries','Position',[1080 y 1190 y+35]);
wire(m,P(m,from,'RConn',idx),P(m,cv,'LConn',1));
wire(m,P(m,cv,'Outport',1),P(m,tw,'Inport',1));
end
function s=num(x),s=sprintf('%.16g',x);end
function write_text(file,s)
fid=fopen(file,'w');assert(fid>=0,['Cannot write ' file]);clean=onCleanup(@()fclose(fid)); %#ok<NASGU>
fprintf(fid,'%s',char(s));
end
