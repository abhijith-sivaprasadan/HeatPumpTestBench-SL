function run_p33(root)
id=strrep(char(java.util.UUID.randomUUID),'-','_');folder=fullfile(root,'results',['run_' id]);mkdir(folder);
diary(fullfile(folder,'console.txt'));cleanup=onCleanup(@()diary('off')); %#ok<NASGU>
m=['HP_Appliance_' id(1:8)];src='HP_Envelope_280c22f3';build_ok=false;results=table();
try
    fprintf('P3.3 %s\n%s\n',folder,version);assert(~bdIsLoaded(src),'Close source model before running');
    check_appliance_controller();
    load_system(fullfile(root,'reference',[src '.slx']));save_system(src,fullfile(folder,[m '.slx']));if bdIsLoaded(src),close_system(src,0);end
    if ~bdIsLoaded(m),load_system(fullfile(folder,[m '.slx']));end
    steady=readtable(fullfile(root,'reference','superheat_target_cases.csv'),'TextType','string');
    nominal=steady(steady.case_id=="nominal",:);assert(height(nominal)==1);
    A0=str2double(strtrim(fileread(fullfile(root,'reference','nominal_area.txt'))));
    mw=get_param(m,'ModelWorkspace');
    % Explicit reset: do not inherit boundary changes from P3.2d's saved model.
    assignin(mw,'rpm_profile',[0 3000;320 3000]);assignin(mw,'area_profile',[0 A0;320 A0]);assignin(mw,'gain_profile',[0 1;320 1]);
    assignin(mw,'appliance_ref',[0 7550;230 7800;320 7800]);
    set_param([m '/CWFlowSource'],'mass_flow',num(nominal.mw_c));set_param([m '/EWFlowSource'],'mass_flow',num(nominal.mw_e));
    set_param([m '/CWInlet'],'reservoir_temperature',num(nominal.tw_c));set_param([m '/EWInlet'],'reservoir_temperature',num(nominal.tw_e));
    set_param([m '/FaultSelection'],'Value','0');set_param([m '/DemandDrop'],'Value','0');set_param([m '/ActuationSelection'],'Value','1');
    set_param([m '/RampRate'],'Value','15');set_param([m '/SpeedFloor'],'Value','2700');set_param([m '/CoordEnable'],'Value','1');
    build(m,root);set_param(m,'StopTime','320','ReturnWorkspaceOutputs','on','SimscapeLogType','all','SimscapeLogLimitData','off','SimscapeLogDecimation',1);
    save_system(m);open_system(m);build_ok=true;
    plan=table(["capacity_nominal";"temperature_nominal";"warm_sink_open_loop";"warm_sink_feedback";"capacity_unreachable";"capacity_refined"], ...
      [0;1;0;0;0;0],[1;1;0;1;1;1],[7550;307.85;7550;7550;7200;7550],[7800;308.05;7700;7700;7200;7800], ...
      [0;0;2;2;0;0],[1e-6;1e-6;1e-6;1e-6;1e-6;1e-8],[.05;.05;.05;.05;.05;.01], ...
      'VariableNames',{'case_id','kind','feedback','ref1','ref2','sink_delta_K','RelTol','MaxStep_s'});
    writetable(plan,fullfile(folder,'plan.csv'));sat=readtable(fullfile(root,'reference','saturation.csv'));
    for j=1:height(plan)
        d=plan(j,:);p=fullfile(folder,char(d.case_id));mkdir(p);
        status="ERROR";message="";warning_text="";warning_id="";physical=false;digital=false;tracking=false;
        err1=NaN;err2=NaN;minSH=NaN;minSC=NaN;minPC=NaN;minPE=NaN;maxRamp=NaN;rpmMin=NaN;rpmMax=NaN;Q=NaN;COP=NaN;Twater=NaN;endRPM=NaN;endI=NaN;
        try
            set_param([m '/CWInlet'],'reservoir_temperature',num(nominal.tw_c+d.sink_delta_K));
            assignin(mw,'appliance_ref',[0 d.ref1;230 d.ref2;320 d.ref2]);
            set_param([m '/ApplianceKind'],'Value',num(d.kind));set_param([m '/ApplianceFeedback'],'Value',num(d.feedback));
            set_param(m,'RelTol',num(d.RelTol),'AbsTol',num(d.RelTol/100),'MaxStep',num(d.MaxStep_s));
            fprintf('CASE_BEGIN %s\n',d.case_id);lastwarn('');s=sim(m,'ReturnWorkspaceOutputs','on');[w,wi]=lastwarn;warning_text=string(w);warning_id=string(wi);
            save(fullfile(p,'raw.mat'),'s','-v7.3');
            names={'sv_applied','sv_mode','sv_permit','sv_fault','sv_pump','omega','torque','p1','p2','p3','T1','T2','T3','T4','CTi','CTo','ETi','ETo','Cmi','Emi','m1','m2','m3','m4','Cfi','Cfo','Efi','Efo','area_applied','area_command','app_ref','app_request','app_error','app_ff','app_i'};
            t=(0:.02:320)';for k=1:numel(names),ts=s.get(names{k});t=[t;ts.Time(:)];end
            t=unique(t(t>=0&t<=320));T=table(t);
            for k=1:numel(names)
                n=names{k};method='linear';if startsWith(n,'sv_')||startsWith(n,'app_')||strcmp(n,'area_command'),method='previous';end
                T.(n)=sample(s,n,t,method);
            end
            T.rpm=T.omega*60/(2*pi);T.Qc=T.Cfo-T.Cfi;T.Qe=T.Efi-T.Efo;T.shaft=T.omega.*T.torque;
            T.SH=T.T1-interp1(sat.p_Pa,sat.T_sat_K,T.p1);T.SC=interp1(sat.p_Pa,sat.T_sat_K,T.p3)-T.T3;
            T.pinchC=min(T.T2-T.CTo,T.T3-T.CTi);T.pinchE=min(T.ETi-T.T1,T.ETo-T.T4);
            assert(all(isfinite(T.SH)&isfinite(T.SC)),'Outside saturation property table');
            tt=(0:320)';rpm=sample(s,'sv_applied',tt,'previous');md=zeros(size(tt));md(tt>=120)=1;md(tt>=150)=2;
            maxRamp=max(abs(diff(rpm)));rpmMin=min(rpm);rpmMax=max(rpm);endRPM=rpm(end);endI=T.app_i(end);
            digital=all(sample(s,'sv_mode',tt,'previous')==md & sample(s,'sv_fault',tt,'previous')==0 & sample(s,'sv_permit',tt,'previous')==double(md==2) & sample(s,'sv_pump',tt,'previous')==double(ismember(md,[1 2]))) && maxRamp<=15+1e-6 && rpmMin>=2700-1e-6 && rpmMax<=3000+1e-6 && max(abs(sample(s,'omega',tt,'linear')*60/(2*pi)-rpm))<=1 && all(rpm(tt<=160)==3000);
            minSH=min(T.SH);minSC=min(T.SC);minPC=min(T.pinchC);minPE=min(T.pinchE);
            physical=minSH>=3 && minSC>0 && minPC>0 && minPE>0 && all(T.m1>0 & T.m2>0 & T.m3>0 & T.m4>0) && strlength(warning_text)==0;
            actual=T.Qc;tol=75;if d.kind==1,actual=T.CTo;tol=.05;end
            err1=avg(t,abs(actual-d.ref1),215,225);err2=avg(t,abs(actual-d.ref2),305,315);
            Q=avg(t,T.Qc,305,315);COP=Q/avg(t,T.shaft,305,315);Twater=avg(t,T.CTo,305,315);
            if d.case_id=="capacity_unreachable"
                tracking=abs(endRPM-2700)<=1 && abs(endI)<=250 && err2>75; % intentional shortfall, no false attainment
            elseif d.feedback==0
                tracking=false; % comparator, not qualification claim
            else
                tracking=err1<=tol && err2<=tol;
            end
            if physical&&digital
                if d.feedback==0,status="REFERENCE";elseif tracking,status="PASS";else,status="FLAGGED";end
            else,status="FLAGGED";end
            writetable(T,fullfile(p,'trace.csv'));
            try,plot_case(T,d,p);catch pe,write_text(fullfile(p,'plot_error.txt'),pe.message);end
        catch e
            message=string(e.message);write_text(fullfile(p,'error.txt'),getReport(e,'extended','hyperlinks','off'));
        end
        row=table(d.case_id,status,message,warning_text,warning_id,physical,digital,tracking,err1,err2,minSH,minSC,minPC,minPE,maxRamp,rpmMin,rpmMax,endRPM,endI,Q,COP,Twater, ...
         'VariableNames',{'case_id','status','message','last_warning','warning_id','physical_screen','digital_screen','tracking_or_saturation_screen','MAE_first','MAE_second','min_SH_K','min_SC_K','min_pinchC_K','min_pinchE_K','max_ramp_rpm_s','min_rpm','max_rpm','end_rpm','end_integrator_rpm','mean_Qc_W','shaft_COP','mean_outlet_K'});
        results=[results;row];writetable(results,fullfile(folder,'cases.csv'));disp(row);fprintf('CASE_END %s\n',d.case_id);
    end
catch e
    fprintf(2,'Build/campaign error: %s\n',e.message);write_text(fullfile(folder,'build_error.txt'),getReport(e,'extended','hyperlinks','off'));
end
n=0;passed=0;improvement=NaN;refSH=NaN;refQ=NaN;comparison=false;refinement=false;
if ~isempty(results)
 n=nnz(results.status~="ERROR");passed=nnz(results.status=="PASS");
 a=find(results.case_id=="warm_sink_open_loop");b=find(results.case_id=="warm_sink_feedback");
 if numel(a)==1&&numel(b)==1,ea=mean([results.MAE_first(a),results.MAE_second(a)]);eb=mean([results.MAE_first(b),results.MAE_second(b)]);if ea>0,improvement=1-eb/ea;end;comparison=results.status(a)=="REFERENCE"&&results.status(b)=="PASS"&&improvement>=.5;end
 a=find(results.case_id=="capacity_nominal");b=find(results.case_id=="capacity_refined");
 if numel(a)==1&&numel(b)==1,refSH=abs(results.min_SH_K(a)-results.min_SH_K(b));refQ=abs(results.mean_Qc_W(a)-results.mean_Qc_W(b));refinement=results.status(a)=="PASS"&&results.status(b)=="PASS"&&refSH<=.2&&refQ<=20;end
end
summary=struct('build_ok',build_ok,'attempted',height(results),'completed',n,'pass_count',passed,'expected_pass_count',5,'warm_sink_error_reduction_fraction',improvement,'warm_sink_comparison_screen',comparison,'refinement_SH_K',refSH,'refinement_capacity_W',refQ,'refinement_screen',refinement,'candidate_appliance_gate',n==6&&passed==5&&comparison&&refinement,'scope','Hot-running virtual appliance capacity and outlet water temperature control, fixed boundaries; full warning audit required; no physical startup/shutdown or experimental validation');
write_text(fullfile(folder,'summary.json'),jsonencode(summary,'PrettyPrint',true));disp(summary);
diary off;zip([folder '.zip'],folder);fprintf('Upload evidence: %s.zip\n',folder);
end
function build(m,root)
% Reuse existing supervisor, applied speed state and inner expansion-valve loop.
add_block('simulink/Math Operations/Sum',[m '/ApplianceHeat'],'Inputs','+-','Position',[4200 500 4240 540]);
wire(m,'PS_Cfo/1','ApplianceHeat/1');wire(m,'PS_Cfi/1','ApplianceHeat/2');
add_block('simulink/Signal Routing/Switch',[m '/ApplianceMeasurement'],'Threshold','.5','Criteria','u2 >= Threshold','Position',[4340 490 4380 560]);
add_block('simulink/Sources/Constant',[m '/ApplianceKind'],'Value','0','Position',[4200 590 4240 620]);
add_block('simulink/Sources/Constant',[m '/ApplianceFeedback'],'Value','1','Position',[4200 650 4240 680]);
wire(m,'PS_CTo/1','ApplianceMeasurement/1');wire(m,'ApplianceKind/1','ApplianceMeasurement/2');wire(m,'ApplianceHeat/1','ApplianceMeasurement/3');
add_block('simulink/Discrete/Zero-Order Hold',[m '/ApplianceSample'],'SampleTime','1','Position',[4430 510 4490 550]);wire(m,'ApplianceMeasurement/1','ApplianceSample/1');
add_block('simulink/Sources/From Workspace',[m '/ApplianceReference'],'VariableName','appliance_ref','Interpolate','off','OutputAfterFinalValue','Holding final value','SampleTime','1','Position',[4340 400 4410 440]);
add_block('simulink/User-Defined Functions/MATLAB Function',[m '/ApplianceController'],'Position',[4620 460 4780 690]);
r=sfroot;c=r.find('-isa','Stateflow.EMChart','Path',[m '/ApplianceController']);assert(numel(c)==1);c.Script=fileread(fullfile(root,'matlab','appliance_controller.m'));
add_block('simulink/Discrete/Unit Delay',[m '/ApplianceIntegrator'],'InitialCondition','0','SampleTime','1','Position',[4860 690 4920 730]);
assert(strcmp(get_param([m '/ApplianceReference'],'OutputAfterFinalValue'),'Holding final value') && strcmp(get_param([m '/ApplianceReference'],'Interpolate'),'off'),'Reference block must use zero-order hold with final-value hold');
wire(m,'ApplianceReference/1','ApplianceController/1');wire(m,'ApplianceSample/1','ApplianceController/2');
wire(m,'SVSpeedState/1','ApplianceController/3');wire(m,'ApplianceIntegrator/1','ApplianceController/4');wire(m,'Supervisor/2','ApplianceController/5');wire(m,'SVTime/1','ApplianceController/6');wire(m,'ApplianceKind/1','ApplianceController/7');wire(m,'ApplianceFeedback/1','ApplianceController/8');
wire(m,'ApplianceController/2','ApplianceIntegrator/1');
delete_line(m,'RPM/1','SVRequestedRPM/1');wire(m,'ApplianceController/1','SVRequestedRPM/1');
logs(m,'ApplianceReference/1','app_ref',5000,400);logs(m,'ApplianceController/1','app_request',5000,450);logs(m,'ApplianceController/3','app_error',5000,500);logs(m,'ApplianceController/4','app_ff',5000,550);logs(m,'ApplianceIntegrator/1','app_i',5000,600);
end
function logs(m,src,n,x,y)
dst=['Log_' n];add_block('simulink/Sinks/To Workspace',[m '/' dst],'VariableName',n,'SaveFormat','Timeseries','Position',[x y x+120 y+30]);wire(m,src,[dst '/1']);
end
function wire(m,a,b),add_line(m,a,b,'autorouting','on');end
function x=sample(s,n,t,method)
ts=s.get(n);tt=ts.Time(:);v=ts.Data(:);assert(numel(tt)==numel(v)&&all(isfinite(v))&&tt(1)<=1e-7&&tt(end)>=t(end)-1e-7,['Incomplete ' n]);[tt,ix]=unique(tt,'last');v=v(ix);x=interp1(tt,v,min(max(t,tt(1)),tt(end)),method);
end
function y=avg(t,x,a,b)
ii=t>a&t<b;tt=[a;t(ii);b];xx=interp1(t,x,tt);y=trapz(tt,xx)/(b-a);
end
function plot_case(T,d,p)
f=figure('Visible','off');c=onCleanup(@()close(f));tiledlayout(2,2);
nexttile;if d.kind==1,plot(T.t,T.CTo);ylabel('Water outlet (K)');else,plot(T.t,T.Qc);ylabel('Capacity (W)');end;hold on;stairs(T.t,T.app_ref,'--');xlim([150 320]);legend('Measured','Target');
nexttile;plot(T.t,T.SH);yline(3,'--');xlim([150 320]);ylabel('SH (K)');
nexttile;plot(T.t,[T.sv_applied T.app_request]);xlim([150 320]);ylabel('rpm');legend('Applied','Requested');
nexttile;plot(T.t,T.CTo-273.15);xlim([150 320]);ylabel('Water outlet (C)');
exportgraphics(f,fullfile(p,'appliance.png'),'Resolution',150);
end
function s=num(x),s=sprintf('%.16g',x);end
function write_text(file,s),fid=fopen(file,'w');assert(fid>=0);clean=onCleanup(@()fclose(fid));fprintf(fid,'%s',char(s));end %#ok<NASGU>
