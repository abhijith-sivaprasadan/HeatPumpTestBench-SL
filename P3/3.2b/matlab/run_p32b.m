function run_p32b(root)
% Native plant + proven supervisor: hot-running shadow and actuator probes.
id=strrep(char(java.util.UUID.randomUUID),'-','_');folder=fullfile(root,'results',['run_' id]);mkdir(folder);
diary(fullfile(folder,'console.txt'));cleanup=onCleanup(@()diary('off')); %#ok<NASGU>
m=['HP_Integration_' id(1:8)];p0='HP_Feedback_b03e94a5';c0='HP_Supervisor_274231bb';
build_ok=false;results=table();
try
    fprintf('P3.2b %s\n%s\n',folder,version);
    assert(~bdIsLoaded(p0)&&~bdIsLoaded(c0),'Close source models before running');
    load_system(fullfile(root,'reference',[p0 '.slx']));
    save_system(p0,fullfile(folder,[m '.slx']));
    if bdIsLoaded(p0),close_system(p0,0);end
    if ~bdIsLoaded(m),load_system(fullfile(folder,[m '.slx']));end
    load_system(fullfile(root,'reference',[c0 '.slx']));
    integrate(m,c0);close_system(c0,0);
    A0=str2double(strtrim(fileread(fullfile(root,'reference','nominal_area.txt'))));
    steady=readtable(fullfile(root,'reference','superheat_target_cases.csv'),'TextType','string');
    rpm_grid=[2700;3000;3300];scale_grid=NaN(3,1);keys=["rpm_2700";"nominal";"rpm_3300"];
    for k=1:3
        ix=steady.rpm==rpm_grid(k)&steady.case_id==keys(k);assert(nnz(ix)==1);scale_grid(k)=steady.required_area_scale(ix);
    end
    scale_grid=scale_grid/scale_grid(2);
    mw=get_param(m,'ModelWorkspace');
    assignin(mw,'rpm_profile',[0 3000;210 3000]);assignin(mw,'area_profile',[0 A0;210 A0]);assignin(mw,'gain_profile',[0 1;210 1]);
    set_param([m '/FeedbackEnable'],'Value','1');
    set_param(m,'StopTime','210','ReturnWorkspaceOutputs','on','RelTol','1e-6','AbsTol','1e-8','MaxStep','.05','SimscapeLogType','all','SimscapeLogLimitData','off','SimscapeLogDecimation',1);
    save_system(m);open_system(m);build_ok=true;
    plan=table(["shadow_nominal";"shadow_speed_up";"shadow_no_demand";"shadow_invalid";"shadow_flow";"derate_probe";"zero_speed_probe"], ...
       [0;0;0;1;2;1;1],[0;0;0;0;0;1;2],[0;1;0;0;0;0;0],[0;0;1;0;0;0;0], ...
       'VariableNames',{'case_id','inject_fault','actuation_mode','speed_up','drop_demand'});
    writetable(plan,fullfile(folder,'plan.csv'));
    for j=1:height(plan)
        d=plan(j,:);p=fullfile(folder,char(d.case_id));mkdir(p);
        status="ERROR";message="";supervisor_match=false;actuator_match=false;physical_complete=false;
        minSH=NaN;minSpeed=NaN;finalSpeed=NaN;maxP=NaN;finalQc=NaN;finalShaft=NaN;
        try
            rpm=[0 3000;160 3000;165 3000+150*d.speed_up;190 3000+150*d.speed_up;195 3000;210 3000];
            assignin(mw,'rpm_profile',rpm);assignin(mw,'area_profile',[rpm(:,1) A0*interp1(rpm_grid,scale_grid,rpm(:,2),'linear')]);
            set_param([m '/FaultSelection'],'Value',num(d.inject_fault));set_param([m '/ActuationSelection'],'Value',num(d.actuation_mode));set_param([m '/DemandDrop'],'Value',num(d.drop_demand));
            fprintf('%s\n',d.case_id);s=sim(m,'ReturnWorkspaceOutputs','on');
            save(fullfile(p,'raw.mat'),'s','rpm','-v7.3');
            t=(0:210)';T=table(t);
            for n={'sv_mode','sv_permit','sv_pump','sv_fault','sv_demand','sv_valid','sv_flow','sv_Tout','sv_SH','sv_p','sv_target','sv_applied','sv_armed'}
                method='previous';if strcmp(n{1},'sv_applied')&&d.actuation_mode==0,method='linear';end
                T.(n{1})=sample(s,n{1},t,method);
            end
            for n={'omega','torque','Cmi','CTo','Cfi','Cfo','Efi','Efo','p1','p2','T1','T2','m1','m2','m3','m4','area_applied'}
                T.(n{1})=sample(s,n{1},t,'linear');
            end
            T.rpm_measured=T.omega*60/(2*pi);T.Qc=T.Cfo-T.Cfi;T.Qe=T.Efi-T.Efo;T.shaft=T.omega.*T.torque;
            sat=readtable(fullfile(root,'reference','saturation.csv'));T.SH_physical=T.T1-interp1(sat.p_Pa,sat.T_sat_K,T.p1);
            % Independent frozen nominal prediction; unexpected physical trips are failures to investigate, not silently waived.
            expected_mode=zeros(size(t));expected_mode(t>=120)=1;expected_mode(t>=150)=2;
            expected_fault=zeros(size(t));
            if d.drop_demand,expected_mode(t>=180)=4;expected_mode(t>=200)=0;end
            if d.inject_fault,expected_mode(t>=180)=3;expected_fault(t>=180)=1;if d.inject_fault==2,expected_fault(t>=180)=3;end,end
            T.expected_mode=expected_mode;T.expected_fault=expected_fault;
            T.expected_permit=double(expected_mode==2);T.expected_pump=double(ismember(expected_mode,[1 2 4]));
            supervisor_match=all(T.sv_mode==T.expected_mode & T.sv_fault==T.expected_fault & T.sv_permit==T.expected_permit & T.sv_pump==T.expected_pump);
            if d.actuation_mode==0
                T.expected_speed=interp1(rpm(:,1),rpm(:,2),t);
            elseif d.actuation_mode==1
                T.expected_speed=max(2850,3000-75*max(t-180,0));
            else
                T.expected_speed=max(0,3000-300*max(t-180,0));
            end
            actuator_match=all(abs(T.sv_applied-T.expected_speed)<=1e-7)&&all(abs(T.rpm_measured-T.sv_applied)<=1);
            physical_complete=true;minSH=min(T.SH_physical);minSpeed=min(T.rpm_measured);finalSpeed=T.rpm_measured(end);maxP=max(T.p2);finalQc=T.Qc(end);finalShaft=T.shaft(end);
            writetable(T,fullfile(p,'trace.csv'));
            if d.actuation_mode==2,status="OBSERVED";message="Zero-speed feasibility only; inspect warnings and phase/energy/inventory";elseif supervisor_match&&actuator_match,status="PASS";else,status="FAIL";message="Unexpected supervisor trace or speed tracking";end
        catch e
            message=string(e.message);write_text(fullfile(p,'error.txt'),getReport(e,'extended','hyperlinks','off'));
        end
        row=table(d.case_id,status,message,supervisor_match,actuator_match,physical_complete,minSH,minSpeed,finalSpeed,maxP,finalQc,finalShaft,'VariableNames',{'case_id','status','message','supervisor_match','actuator_match','physical_complete','min_SH_K','min_speed_rpm','final_speed_rpm','max_p2_Pa','final_Qc_W','final_shaft_W'});
        results=[results;row];writetable(results,fullfile(folder,'cases.csv'));disp(row);
    end
catch e
    fprintf(2,'Build/campaign error: %s\n',e.message);write_text(fullfile(folder,'build_error.txt'),getReport(e,'extended','hyperlinks','off'));
end
pass=0;if ~isempty(results),pass=nnz(results.status=="PASS");end
summary=struct('build_ok',build_ok,'attempted',height(results),'shadow_and_derate_passes',pass,'interface_gate',pass==6,'zero_speed_qualification',false,'startup_qualification',false,'physical_safety_qualification',false,'scope','Hot-running shadow and derate/zero-speed feasibility; commissioning bypass until first permit; no physical shutdown assurance');
write_text(fullfile(folder,'summary.json'),jsonencode(summary,'PrettyPrint',true));disp(summary);
diary off;zip([folder '.zip'],folder);fprintf('Upload evidence: %s.zip\n',folder);
end
function integrate(m,c0)
% Copy host-verified chart and classifier, not the synthetic MIL source.
add_block([c0 '/Supervisor'],[m '/Supervisor'],'Position',[2800 100 2980 350]);
add_block([c0 '/SafetyClassifier'],[m '/SafetyClassifier'],'Position',[2600 100 2730 230]);
add_block('simulink/Sources/Clock',[m '/SVClock'],'Position',[2180 600 2220 640]);
zoh(m,'SVClock','SVTime',2230,600);
zoh(m,'PS_Cmi','SVFlow',2200,680);zoh(m,'PS_CTo','SVTout',2200,730);zoh(m,'MeasuredSH','SVSH',2200,780);zoh(m,'PS_p2','SVPressure',2200,830);
for n={'FaultSelection','ActuationSelection','DemandDrop','SVReset'}
    add_block('simulink/Sources/Constant',[m '/' n{1}],'Value','0');
end
add_block('simulink/User-Defined Functions/MATLAB Function',[m '/SVStimulus'],'Position',[2440 620 2560 800]);
set_script(m,'SVStimulus',sprintf(['function [demand,valid,flow]=fcn(t,raw,inject,drop)\n' ...
    'demand=double(~(drop==1 && t>=180)); valid=1; flow=raw;\n' ...
    'if t>=180 && inject==1\n valid=0;\nelseif t>=180 && inject==2\n flow=.299;\nend\nend\n']));
wire(m,'SVTime/1','SVStimulus/1');wire(m,'SVFlow/1','SVStimulus/2');wire(m,'FaultSelection/1','SVStimulus/3');wire(m,'DemandDrop/1','SVStimulus/4');
wire(m,'SVStimulus/1','Supervisor/1');wire(m,'SVReset/1','Supervisor/2');
wire(m,'SVStimulus/2','SafetyClassifier/1');wire(m,'SVStimulus/3','SafetyClassifier/2');
wire(m,'SVTout/1','SafetyClassifier/3');wire(m,'SVSH/1','SafetyClassifier/4');wire(m,'SVPressure/1','SafetyClassifier/5');
for k=1:3,wire(m,sprintf('SafetyClassifier/%d',k),sprintf('Supervisor/%d',k+2));end
wire(m,'SVTime/1','Supervisor/6');
% Explicit delayed actuation: while not armed, model remains in hot commissioning bypass.
% Once permit is seen, loss of permit ramps speed down. Mode 1 stops at 2850;
% mode 2 probes zero. Shadow mode bypasses this entire speed command path.
zoh(m,'RPM','SVRequestedRPM',2550,850);
add_block('simulink/Discrete/Unit Delay',[m '/SVSpeedState'],'SampleTime','1','InitialCondition','3000','Position',[3000 600 3060 640]);
add_block('simulink/Discrete/Unit Delay',[m '/SVArmedState'],'SampleTime','1','InitialCondition','0','Position',[3000 690 3060 730]);
add_block('simulink/User-Defined Functions/MATLAB Function',[m '/SVActuator'],'Position',[2790 600 2930 740]);
set_script(m,'SVActuator',sprintf(['function [next,armed]=fcn(request,permit,prev,wasarmed,select)\n' ...
 'armed=double(wasarmed==1 || permit==1); next=request;\n' ...
 'if armed==1 && permit==0\n if select==2\n next=max(0,prev-300);\n elseif select==1\n next=max(2850,prev-75);\n end\nend\nend\n']));
wire(m,'SVRequestedRPM/1','SVActuator/1');wire(m,'Supervisor/2','SVActuator/2');wire(m,'SVSpeedState/1','SVActuator/3');wire(m,'SVArmedState/1','SVActuator/4');wire(m,'ActuationSelection/1','SVActuator/5');
wire(m,'SVActuator/1','SVSpeedState/1');wire(m,'SVActuator/2','SVArmedState/1');
delete_line(m,'RPM/1','RPM_to_PS/1');
add_block('simulink/Signal Routing/Switch',[m '/SVSpeedSelect'],'Threshold','.5','Criteria','u2 >= Threshold','Position',[3150 600 3190 660]);
wire(m,'SVSpeedState/1','SVSpeedSelect/1');wire(m,'ActuationSelection/1','SVSpeedSelect/2');wire(m,'RPM/1','SVSpeedSelect/3');wire(m,'SVSpeedSelect/1','RPM_to_PS/1');
src={'Supervisor/1','Supervisor/2','Supervisor/3','Supervisor/4','SVStimulus/1','SVStimulus/2','SVStimulus/3','SVTout/1','SVSH/1','SVPressure/1','SVRequestedRPM/1','SVSpeedSelect/1','SVArmedState/1'};
names={'sv_mode','sv_permit','sv_pump','sv_fault','sv_demand','sv_valid','sv_flow','sv_Tout','sv_SH','sv_p','sv_target','sv_applied','sv_armed'};
for k=1:numel(names)
    dst=['Log_' names{k}];add_block('simulink/Sinks/To Workspace',[m '/' dst],'VariableName',names{k},'SaveFormat','Timeseries','Position',[3300 60+40*k 3420 85+40*k]);
    wire(m,src{k},[dst '/1']);
end
end
function zoh(m,src,name,x,y)
add_block('simulink/Discrete/Zero-Order Hold',[m '/' name],'SampleTime','1','Position',[x y x+60 y+30]);wire(m,[src '/1'],[name '/1']);
end
function set_script(m,name,script)
r=sfroot;c=r.find('-isa','Stateflow.EMChart','Path',[m '/' name]);assert(numel(c)==1);c.Script=script;
end
function wire(m,a,b),add_line(m,a,b,'autorouting','on');end
function x=sample(s,n,t,method)
ts=s.get(n);tt=ts.Time(:);v=ts.Data(:);assert(numel(tt)==numel(v)&&all(isfinite(v))&&tt(1)<=1e-7&&tt(end)>=t(end)-1e-7,['Incomplete ' n]);[tt,ix]=unique(tt,'last');v=v(ix);x=interp1(tt,v,min(max(t,tt(1)),tt(end)),method);
end
function s=num(x),s=sprintf('%.16g',x);end
function write_text(file,s),fid=fopen(file,'w');assert(fid>=0);clean=onCleanup(@()fclose(fid));fprintf(fid,'%s',char(s));end %#ok<NASGU>
