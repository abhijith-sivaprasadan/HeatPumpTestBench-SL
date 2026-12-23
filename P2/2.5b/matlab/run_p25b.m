function run_p25b(root)
% Native closed refrigerant loop feasibility; no product validation.
id=strrep(char(java.util.UUID.randomUUID),'-','_');
folder=fullfile(root,'results',['run_' id]);mkdir(folder);
diary(fullfile(folder,'console.txt')); c=onCleanup(@()diary('off')); %#ok<NASGU>
m=['HP_Closed_' id(1:8)]; results=table(); build_ok=false; logging=false;
try
    fprintf('P2.5b: %s\n%s\n',folder,version);
    build(m,root);
    try
        set_param(m,'SimscapeLogType','all');logging=true;
    catch le
        fprintf('Optional internal logging unavailable: %s\n',le.message);
    end
    set_param([m '/R134a'],'q_rev','1e-5','q_rev_unit','Pa');
    save_system(m,fullfile(folder,[m '.slx']));open_system(m);build_ok=true;
    sat=readtable(fullfile(root,'reference','saturation.csv'));
    plan=[1e-5 1e-6 .5;1e-6 1e-6 .5;1e-7 1e-6 .5;1e-7 1e-8 .1];
    for k=1:size(plan,1)
        q=plan(k,1);tol=plan(k,2);step=plan(k,3);
        row=empty_row(k,q,tol,step);
        try
            set_param([m '/R134a'],'q_rev',num(q),'q_rev_unit','Pa');
            set_param(m,'RelTol',num(tol),'AbsTol',num(tol/100),'MaxStep',num(step));
            s=sim(m,'ReturnWorkspaceOutputs','on');
            save(fullfile(folder,sprintf('case_%02d_raw.mat',k)),'s','-v7.3');
            [row,trace]=assess(s,row,sat);
            writetable(trace,fullfile(folder,sprintf('case_%02d_sampled.csv',k)));
            try,plot_case(trace,folder,k);catch pe,write_text(fullfile(folder,sprintf('case_%02d_plot_error.txt',k)),pe.message);end
        catch e
            row.status="ERROR";row.message=string(e.message);
            write_text(fullfile(folder,sprintf('case_%02d_error.txt',k)),getReport(e,'extended','hyperlinks','off'));
        end
        results=[results;row]; %#ok<AGROW>
        writetable(results,fullfile(folder,'cases.csv'));
        fprintf('%d %s | Qc %.1f W Qe %.1f W shaft %.1f W SH %.2f K SC %.2f K | %s\n',k,row.status,row.Qc_W,row.Qe_W,row.shaft_W,row.SH_K,row.SC_K,row.message);
    end
catch e
    fprintf(2,'Build/campaign error: %s\n',e.message);
    write_text(fullfile(folder,'build_error.txt'),getReport(e,'extended','hyperlinks','off'));
    if bdIsLoaded(m)
        try,save_system(m,fullfile(folder,[m '_incomplete.slx']));catch,end
    end
end
converged=false;
if height(results)==4
    cols={'Qc_W','Qe_W','shaft_W','p1_Pa','p2_Pa','m1_kg_s'};
    a=results{2:3,cols};b=results{3:4,cols};
    d=max(abs(b-a)./max(abs(b),1e-9),[],2);
    conv=table(["q refinement";"solver refinement"],d,'VariableNames',{'comparison','max_relative_change'});
    writetable(conv,fullfile(folder,'convergence.csv'));
    converged=all(d<=.005)&&all(results.status(2:4)=="FEASIBLE")&& ...
        all(abs(diff(results.SH_K(2:4)))<=.1)&&all(abs(diff(results.SC_K(2:4)))<=.1);
end
summary=struct('build_ok',build_ok,'internal_logging_requested',logging,'attempted',height(results), ...
 'nominal_feasibility_and_refinement',converged,'dynamic_qualification',false,'charge_qualification',false, ...
 'scope','300 s native closed refrigerant nominal feasibility only; no charge, startup, fault, or hardware validation');
write_text(fullfile(folder,'summary.json'),jsonencode(summary,'PrettyPrint',true));
disp(summary);diary off;zip([folder '.zip'],folder);fprintf('Upload evidence: %s.zip\n',folder);
end
function build(m,root)
ref=fullfile(root,'reference');
files={'HP_Compressor_43a7c14c.slx','HP_condenser_b013cd65.slx','HP_evaporator_b013cd65.slx','HP_Valve_f5a9944e.slx'};
src=cell(1,4);
for i=1:4
    [~,name]=fileparts(files{i});src{i}=name;
    if bdIsLoaded(name),error('Close existing source model %s before running to avoid stale settings.',name);end
    load_system(fullfile(ref,files{i}));
end
C=src{1};Hc=src{2};He=src{3};V=src{4};
load_system('simulink');new_system(m);
set_param(m,'Solver','ode15s','RelTol','1e-6','AbsTol','1e-8','MaxStep','.5','StopTime','300','ReturnWorkspaceOutputs','on');
% Copy host-proven parameterizations, not whole boundary-conditioned models.
cp(C,'Compressor',m,'Compressor',[400 200 500 280]);
cp(C,'SpeedSource',m,'SpeedSource',[350 390 410 450]);
cp(C,'Torque',m,'Torque',[455 390 515 450]);
cp(C,'Motion',m,'Motion',[555 390 615 450]);
cp(C,'Ground',m,'Ground',[410 520 450 555]);
cp(C,'RPM',m,'RPM',[150 410 210 440]);set_param([m '/RPM'],'Value','3000');
cp(C,'RPM_to_PS',m,'RPM_to_PS',[250 410 300 440]);
cp(C,'R134a',m,'R134a',[120 80 175 130]);
cp(C,'Solver',m,'Solver',[120 155 175 205]);
cp(Hc,'HX',m,'Condenser',[700 185 815 325]);
cp(He,'HX',m,'Evaporator',[700 550 815 690]);
cp(V,'Valve',m,'Valve',[980 390 1075 460]);
cp(V,'Area',m,'Area',[950 500 1010 530]);
cp(V,'Area_to_PS',m,'Area_to_PS',[1050 500 1100 530]);
nom=jsondecode(fileread(fullfile(ref,'valve_nominal.json')));
set_param([m '/Area'],'Value',num(nom.effective_area_Bernoulli_m2/.64));
wire(m,P(m,'SpeedSource','LConn',1),P(m,'Torque','LConn',1));
wire(m,P(m,'Torque','RConn',1),P(m,'Compressor','RConn',2));
wire(m,P(m,'SpeedSource','RConn',2),P(m,'Ground','LConn',1));
wire(m,P(m,'Compressor','LConn',2),P(m,'Ground','LConn',1));
wire(m,P(m,'Compressor','RConn',2),P(m,'Motion','LConn',1));
wire(m,P(m,'Ground','LConn',1),P(m,'Motion','RConn',1));
wire(m,P(m,'RPM','Outport',1),P(m,'RPM_to_PS','Inport',1));
wire(m,P(m,'RPM_to_PS','RConn',1),P(m,'SpeedSource','RConn',1));
wire(m,P(m,'Area','Outport',1),P(m,'Area_to_PS','Inport',1));
wire(m,P(m,'Area_to_PS','RConn',1),P(m,'Valve','LConn',2));
% Flow sensors face the physical direction of each refrigerant link.
from=[P(m,'Evaporator','LConn',2),P(m,'Compressor','RConn',1),P(m,'Condenser','LConn',2),P(m,'Valve','RConn',1)];
to=[P(m,'Compressor','LConn',1),P(m,'Condenser','LConn',1),P(m,'Valve','LConn',1),P(m,'Evaporator','LConn',1)];
n=0;
for i=1:4
    f=sprintf('RFlow%d',i);p=sprintf('RPressure%d',i);t=sprintf('RTemperature%d',i);h=sprintf('REnthalpy%d',i);
    x=260+200*(i-1);
    cp(V,'InletFlow',m,f,[x 740 x+60 790]);
    cp(V,'InPressure',m,p,[x 810 x+50 850]);
    cp(V,'InTemperature',m,t,[x 870 x+50 910]);
    cp(V,'InEnthalpy',m,h,[x 930 x+50 970]);
    wire(m,from(i),P(m,f,'LConn',1));wire(m,P(m,f,'RConn',1),to(i));
    for z={p,t,h},wire(m,to(i),P(m,z{1},'LConn',1));end
    n=n+1;sig(m,V,f,2,sprintf('m%d',i),'kg/s',n);
    n=n+1;sig(m,V,f,3,sprintf('phi%d',i),'W',n);
    n=n+1;sig(m,V,p,1,sprintf('p%d',i),'Pa',n);
    n=n+1;sig(m,V,t,1,sprintf('T%d',i),'K',n);
    n=n+1;sig(m,V,h,1,sprintf('h%d',i),'J/kg',n);
end
wire(m,to(1),P(m,'R134a','RConn',1));wire(m,to(1),P(m,'Solver','RConn',1));
n=n+1;sig(m,V,'Torque',2,'torque','N*m',n);
n=n+1;sig(m,V,'Motion',2,'omega','rad/s',n);
% Independent water calorimetry circuits (open water side only).
for j=1:2
    if j==1,S=Hc;pre='C';hx='Condenser';tw=303.15;mw=.3827751196172249;
    else,S=He;pre='E';hx='Evaporator';tw=285.15;mw=.3099460581274049;end
    blocks={'WInlet','WInFlow','WOutFlow','WFlowSource','WSink','Water','W_in_T','W_out_T'};
    for k=1:numel(blocks)
        x=100+140*(k-1);y=1030+180*(j-1);
        cp(S,blocks{k},m,[pre blocks{k}],[x y x+70 y+55]);
    end
    set_param([m '/' pre 'WInlet'],'reservoir_pressure','200000','reservoir_temperature',num(tw));
    set_param([m '/' pre 'WSink'],'reservoir_pressure','200000','reservoir_temperature','298.15');
    set_param([m '/' pre 'WFlowSource'],'mass_flow',num(mw));
    a=P(m,hx,'RConn',2);b=P(m,hx,'RConn',1);
    wire(m,P(m,[pre 'WInlet'],'LConn',1),P(m,[pre 'WInFlow'],'LConn',1));
    wire(m,P(m,[pre 'WInFlow'],'RConn',1),a);
    wire(m,b,P(m,[pre 'WOutFlow'],'LConn',1));
    wire(m,P(m,[pre 'WOutFlow'],'RConn',1),P(m,[pre 'WFlowSource'],'LConn',1));
    wire(m,P(m,[pre 'WFlowSource'],'RConn',1),P(m,[pre 'WSink'],'LConn',1));
    wire(m,P(m,[pre 'WInlet'],'LConn',1),P(m,[pre 'Water'],'RConn',1));
    wire(m,a,P(m,[pre 'W_in_T'],'LConn',1));wire(m,b,P(m,[pre 'W_out_T'],'LConn',1));
    n=n+1;sig(m,V,[pre 'WInFlow'],2,[pre 'mi'],'kg/s',n);
    n=n+1;sig(m,V,[pre 'WInFlow'],3,[pre 'fi'],'W',n);
    n=n+1;sig(m,V,[pre 'WOutFlow'],2,[pre 'mo'],'kg/s',n);
    n=n+1;sig(m,V,[pre 'WOutFlow'],3,[pre 'fo'],'W',n);
    n=n+1;sig(m,V,[pre 'W_in_T'],1,[pre 'Ti'],'K',n);
    n=n+1;sig(m,V,[pre 'W_out_T'],1,[pre 'To'],'K',n);
end
for i=1:4,close_system(src{i},0);end
end
function cp(src,blk,m,dst,pos)
add_block([src '/' blk],[m '/' dst],'Position',pos);
end
function h=P(m,b,g,i)
p=get_param([m '/' b],'PortHandles');a=p.(g);assert(numel(a)>=i,['Missing port: ' b ' ' g]);h=a(i);
end
function wire(m,a,b)
add_line(m,a,b,'autorouting','on');
end
function sig(m,src,from,idx,var,unit,n)
y=20+42*(n-1);cv=['PS_' var];tw=['Log_' var];
cp(src,'PS_mdot_in',m,cv,[1250 y 1300 y+30]);set_param([m '/' cv],'Unit',unit);
add_block('simulink/Sinks/To Workspace',[m '/' tw],'VariableName',var,'SaveFormat','Timeseries','Position',[1370 y 1500 y+30]);
wire(m,P(m,from,'RConn',idx),P(m,cv,'LConn',1));wire(m,P(m,cv,'Outport',1),P(m,tw,'Inport',1));
end
function names=signals()
names={};
for i=1:4
    for p={'m','phi','p','T','h'},names{end+1}=sprintf('%s%d',p{1},i);end %#ok<AGROW>
end
names=[names,{'torque','omega','Cmi','Cfi','Cmo','Cfo','CTi','CTo','Emi','Efi','Emo','Efo','ETi','ETo'}];
end
function row=empty_row(k,q,tol,step)
row=table(k,q,tol,step,"NOT_RUN","",'VariableNames',{'case_index','q_rev_Pa','RelTol','MaxStep_s','status','message'});
for n={'Qc_W','Qe_W','shaft_W','COP_shaft','mass_spread_kg_s','energy_W','cond_balance_W','evap_balance_W','compressor_balance_W','valve_balance_W','SH_K','SC_K','pinch_c_K','pinch_e_K','p1_Pa','p2_Pa','m1_kg_s','nominal_Qc_error_pct','max_tail_drift'}
    row.(n{1})=NaN;
end
end
function [r,T]=assess(s,r,sat)
% Uniform sampling weights time, not variable solver step counts.
t=(0:.5:300)';T=table(t);tail=t>=240;A=struct();drift=0;
for n=signals()
    k=n{1};ts=s.get(k);tt=ts.Time(:);v=ts.Data(:);
    assert(numel(tt)==numel(v)&&all(isfinite(v))&&all(isfinite(tt))&&tt(1)<=1e-6&&tt(end)>=300-1e-6,['Incomplete signal ' k]);
    [tt,ix]=unique(tt,'last');v=v(ix);x=interp1(tt,v,min(max(t,tt(1)),tt(end)),'linear');
    assert(all(isfinite(x)),['Interpolation failed ' k]);T.(k)=x;
    A.(k)=mean(x(tail));
    if startsWith(k,'m')||(startsWith(k,'p')&&~startsWith(k,'phi'))||any(strcmp(k,{'torque','omega'}))
        drift=max(drift,(max(x(tail))-min(x(tail)))/max(abs(A.(k)),1e-9));
    end
end
r.Qc_W=A.Cfo-A.Cfi;r.Qe_W=A.Efi-A.Efo;r.shaft_W=mean(T.torque(tail).*T.omega(tail));
for x=[T.Cfo(tail)-T.Cfi(tail),T.Efi(tail)-T.Efo(tail)]
    drift=max(drift,(max(x)-min(x))/max(abs(mean(x)),1));
end
r.COP_shaft=r.Qc_W/r.shaft_W;r.mass_spread_kg_s=max([A.m1,A.m2,A.m3,A.m4])-min([A.m1,A.m2,A.m3,A.m4]);
r.energy_W=r.Qc_W-r.Qe_W-r.shaft_W;
r.cond_balance_W=A.phi2-A.phi3-r.Qc_W;r.evap_balance_W=A.phi1-A.phi4-r.Qe_W;
r.compressor_balance_W=A.phi2-A.phi1-r.shaft_W;r.valve_balance_W=A.phi3-A.phi4;
r.SH_K=A.T1-interp1(sat.p_Pa,sat.T_sat_K,A.p1);r.SC_K=interp1(sat.p_Pa,sat.T_sat_K,A.p3)-A.T3;
r.pinch_c_K=min(A.T2-A.CTo,A.T3-A.CTi);r.pinch_e_K=min(A.ETi-A.T1,A.ETo-A.T4);
r.p1_Pa=A.p1;r.p2_Pa=A.p2;r.m1_kg_s=A.m1;r.nominal_Qc_error_pct=100*(r.Qc_W/8000-1);r.max_tail_drift=drift;
tol=max(10,.005*max(abs([r.Qc_W,r.Qe_W,r.shaft_W])));
flags=[drift<=.005,all([A.m1,A.m2,A.m3,A.m4]>0),A.p2>A.p1&&A.p3>A.p4, ...
    all([r.Qc_W,r.Qe_W,r.shaft_W]>0),r.mass_spread_kg_s<=max(1e-6,.001*A.m1), ...
    abs(A.Cmi-A.Cmo)<=.001*abs(A.Cmi)&&abs(A.Emi-A.Emo)<=.001*abs(A.Emi), ...
    max(abs([r.energy_W,r.cond_balance_W,r.evap_balance_W,r.compressor_balance_W,r.valve_balance_W]))<=tol, ...
    r.SH_K>0,r.SC_K>0,r.pinch_c_K>0,r.pinch_e_K>0];
labels=["tail drift","forward refrigerant","pressure lift","positive duties and shaft","refrigerant flow match","water flow match","steady energy closure","superheat","subcooling","condenser terminal approach","evaporator terminal approach"];
if all(flags),r.status="FEASIBLE";r.message="nominal checks passed; not qualification";
else,r.status="REJECTED";r.message=strjoin(labels(~flags),"; ");end
end
function plot_case(T,folder,k)
f=figure('Visible','off');c=onCleanup(@()close(f)); %#ok<NASGU>
tiledlayout(2,2);
nexttile;plot(T.t,[T.p1 T.p2 T.p3 T.p4]/1e6);ylabel('MPa');legend('1','2','3','4');
nexttile;plot(T.t,[T.T1 T.T2 T.T3 T.T4]-273.15);ylabel('deg C');legend('1','2','3','4');
nexttile;plot(T.t,[T.m1 T.m2 T.m3 T.m4]);ylabel('kg/s');legend('1','2','3','4');
nexttile;plot(T.t,[T.Cfo-T.Cfi T.Efi-T.Efo T.torque.*T.omega]/1000);ylabel('kW');legend('Qc','Qe','shaft');
exportgraphics(f,fullfile(folder,sprintf('case_%02d.png',k)),'Resolution',150);
end
function s=num(x),s=sprintf('%.16g',x);end
function write_text(file,s)
fid=fopen(file,'w');assert(fid>=0);clean=onCleanup(@()fclose(fid)); %#ok<NASGU>
fprintf(fid,'%s',char(s));
end
