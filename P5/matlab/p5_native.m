function R=p5_native(repo,folder,id)
% Same P3.3 plant and control, test-only injection into classifier channels.
src='HP_Appliance_92a7acfc';m=['HP_P5Appliance_' id(1:8)];assert(~bdIsLoaded(src));
load_system(fullfile(repo,'evidence','host','P3.3','attempt_02',[src '.slx']));
save_system(src,fullfile(folder,[m '.slx']));if bdIsLoaded(src),close_system(src,0);end
if ~bdIsLoaded(m),load_system(fullfile(folder,[m '.slx']));end
ref=fullfile(repo,'P3','3.3','reference');sat=readtable(fullfile(ref,'saturation.csv'));
steady=readtable(fullfile(ref,'superheat_target_cases.csv'),'TextType','string');n=steady(steady.case_id=="nominal",:);assert(height(n)==1);
A0=str2double(strtrim(fileread(fullfile(ref,'nominal_area.txt'))));mw=get_param(m,'ModelWorkspace');
assignin(mw,'rpm_profile',[0 3000;240 3000]);assignin(mw,'area_profile',[0 A0;240 A0]);assignin(mw,'gain_profile',[0 1;240 1]);
% Nominal feedforward exactly 3000 rpm until loss of permit. Outer controller remains connected.
assignin(mw,'appliance_ref',[0 7994.288843;240 7994.288843]);
set_param([m '/CWFlowSource'],'mass_flow',num(n.mw_c));set_param([m '/EWFlowSource'],'mass_flow',num(n.mw_e));
set_param([m '/CWInlet'],'reservoir_temperature',num(n.tw_c));set_param([m '/EWInlet'],'reservoir_temperature',num(n.tw_e));
set_param([m '/FaultSelection'],'Value','0');set_param([m '/DemandDrop'],'Value','0');set_param([m '/ActuationSelection'],'Value','1');
set_param([m '/RampRate'],'Value','15');set_param([m '/SpeedFloor'],'Value','2700');set_param([m '/CoordEnable'],'Value','1');
set_param([m '/ApplianceKind'],'Value','0');set_param([m '/ApplianceFeedback'],'Value','0');
set_param(m,'StopTime','240','RelTol','1e-6','AbsTol','1e-8','MaxStep','.05','SimscapeLogType','none','ReturnWorkspaceOutputs','on');
% Existing invalid/low-flow injection is unchanged. Add three test-only signal
% replacements, not physical temperature, superheat, or pressure disturbances.
b='P5SensorOverride';add_block('simulink/User-Defined Functions/MATLAB Function',[m '/' b],'Position',[2500 850 2670 1000]);
rt=sfroot;c=rt.find('-isa','Stateflow.EMChart','Path',[m '/' b]);assert(numel(c)==1);
c.Script=sprintf(['function [Tout,SH,p]=fcn(t,rawT,rawSH,rawp,select)\nTout=rawT;SH=rawSH;p=rawp;\n' ...
 'if t>=180\n if select==3\n Tout=328.15;\n elseif select==4\n SH=2.999;\n elseif select==5\n p=1200000;\n end\nend\nend\n']);
wire(m,'SVTime/1',[b '/1']);wire(m,'FaultSelection/1',[b '/5']);
raw={'SVTout','SVSH','SVPressure'};ln={'fault_Tout','fault_SH','fault_pressure'};
for k=1:3
 delete_line(m,[raw{k} '/1'],sprintf('SafetyClassifier/%d',k+2));
 wire(m,[raw{k} '/1'],sprintf('%s/%d',b,k+1));wire(m,sprintf('%s/%d',b,k),sprintf('SafetyClassifier/%d',k+2));
 dst=['Log_' ln{k}];add_block('simulink/Sinks/To Workspace',[m '/' dst],'VariableName',ln{k},'SaveFormat','Timeseries','Position',[5100 800+50*k 5220 830+50*k]);wire(m,sprintf('%s/%d',b,k),[dst '/1']);
end
save_system(m);plan=table(["nominal_reference";"invalid_flag";"low_flow_signal";"overtemperature_signal";"low_SH_signal";"overpressure_signal";"demand_withdrawal"],[0;1;2;3;4;5;0],[0;0;0;0;0;0;1],[0;1;3;2;6;5;0],'VariableNames',{'case_id','inject','drop','expected_fault'});
writetable(plan,fullfile(folder,'native_plan.csv'));R=table();
digital={'sv_mode','sv_permit','sv_pump','sv_fault','sv_applied','sv_valid','sv_flow','sv_demand','sv_Tout','sv_SH','sv_p','fault_Tout','fault_SH','fault_pressure'};
continuous={'omega','torque','p1','p2','p3','T1','T2','T3','T4','CTi','CTo','ETi','ETo','m1','m2','m3','m4','Cfi','Cfo','Efi','Efo','area_applied'};
for j=1:height(plan)
 d=plan(j,:);case_id=d.case_id;completed=false;interface_ok=false;physical_ok=false;input_ok=false;state_ok=false;speed_ok=false;warnings=NaN;min_SH_K=NaN;min_SC_K=NaN;min_pinchC_K=NaN;min_pinchE_K=NaN;min_flow=NaN;final_rpm=NaN;max_command_error=NaN;message="";
 try
  set_param([m '/FaultSelection'],'Value',num(d.inject));set_param([m '/DemandDrop'],'Value',num(d.drop));
  fprintf('NATIVE %s\n',case_id);s=sim(m,'ReturnWorkspaceOutputs','on');warnings=numel(s.SimulationMetadata.ExecutionInfo.WarningDiagnostics);
  t=(0:.02:240)';names=[digital continuous];
  for k=1:numel(names),ts=s.get(names{k});t=[t;ts.Time(:)];end
  t=unique(t(t>=0&t<=240));T=table(t);
  for k=1:numel(names)
   name=names{k};method='linear';if any(strcmp(name,digital)),method='previous';end
   T.(name)=sample(s,name,t,method);
  end
  T.rpm=T.omega*60/(2*pi);T.Qc=T.Cfo-T.Cfi;T.Qe=T.Efi-T.Efo;T.shaft=T.omega.*T.torque;
  T.SH=T.T1-interp1(sat.p_Pa,sat.T_sat_K,T.p1);T.SC=interp1(sat.p_Pa,sat.T_sat_K,T.p3)-T.T3;
  T.pinchC=min(T.T2-T.CTo,T.T3-T.CTi);T.pinchE=min(T.ETi-T.T1,T.ETo-T.T4);
  tt=(0:240)';mode=zeros(size(tt));mode(tt>=120)=1;mode(tt>=150)=2;fault=zeros(size(tt));
  if d.inject>0,mode(tt>=180)=3;fault(tt>=180)=d.expected_fault;elseif d.drop,mode(tt>=180)=4;mode(tt>=200)=0;end
  state_ok=all(sample(s,'sv_mode',tt,'previous')==mode & sample(s,'sv_permit',tt,'previous')==double(mode==2) & sample(s,'sv_pump',tt,'previous')==double(ismember(mode,[1 2 4])) & sample(s,'sv_fault',tt,'previous')==fault);
  rpm=3000*ones(size(tt));if d.inject>0||d.drop,rpm=max(2700,3000-15*max(tt-180,0));end
  applied=sample(s,'sv_applied',tt,'previous');max_command_error=max(abs(applied-rpm));speed_ok=max_command_error<=1e-6 && max(abs(sample(s,'omega',tt,'linear')*60/(2*pi)-applied))<=1;
  active=tt>=180;valid=sample(s,'sv_valid',tt,'previous');flow=sample(s,'sv_flow',tt,'previous');
  demand=sample(s,'sv_demand',tt,'previous');Tout=sample(s,'fault_Tout',tt,'previous');SH=sample(s,'fault_SH',tt,'previous');p=sample(s,'fault_pressure',tt,'previous');
  input_ok=all(valid==double(~(d.inject==1 & active)))&&all(demand==double(~(d.drop==1 & active)));
  if d.inject==2,input_ok=input_ok&&all(flow(active)==.299);end
  if d.inject==3,input_ok=input_ok&&all(Tout(active)==328.15);else,input_ok=input_ok&&all(Tout==sample(s,'sv_Tout',tt,'previous'));end
  if d.inject==4,input_ok=input_ok&&all(SH(active)==2.999);else,input_ok=input_ok&&all(SH==sample(s,'sv_SH',tt,'previous'));end
  if d.inject==5,input_ok=input_ok&&all(p(active)==1200000);else,input_ok=input_ok&&all(p==sample(s,'sv_p',tt,'previous'));end
  interface_ok=input_ok&&state_ok&&speed_ok;min_SH_K=min(T.SH);min_SC_K=min(T.SC);min_pinchC_K=min(T.pinchC);min_pinchE_K=min(T.pinchE);min_flow=min(min(T{:,{'m1','m2','m3','m4'}}));final_rpm=applied(end);
  physical_ok=all(isfinite(T.SH)&isfinite(T.SC))&&min_SH_K>=3&&min_SC_K>0&&min_pinchC_K>0&&min_pinchE_K>0&&min_flow>0&&warnings==0;
  writetable(T,fullfile(folder,[char(case_id) '_native_trace.csv']));completed=true;
 catch e
  message=string(e.message);write_text(fullfile(folder,[char(case_id) '_native_error.txt']),getReport(e,'extended','hyperlinks','off'));
 end
 R=[R;table(case_id,completed,interface_ok,physical_ok,input_ok,state_ok,speed_ok,warnings,min_SH_K,min_SC_K,min_pinchC_K,min_pinchE_K,min_flow,final_rpm,max_command_error,message)];
 writetable(R,fullfile(folder,'native_cases.csv'));disp(R(end,:));
end
end
function wire(m,a,b),add_line(m,a,b,'autorouting','on');end
function v=sample(s,n,t,method)
ts=s.get(n);tt=ts.Time(:);x=ts.Data(:);assert(numel(tt)==numel(x)&&all(isfinite(x))&&tt(1)<=1e-7&&tt(end)>=t(end)-1e-7,['Incomplete ' n]);[tt,ix]=unique(tt,'last');v=interp1(tt,x(ix),min(max(t,tt(1)),tt(end)),method);
end
function s=num(x),s=sprintf('%.16g',x);end
function write_text(file,s),fid=fopen(file,'w');assert(fid>=0);c=onCleanup(@()fclose(fid));fprintf(fid,'%s',char(s));end %#ok<NASGU>
