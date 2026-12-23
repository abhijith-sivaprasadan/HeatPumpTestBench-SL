function names=p4_configure(m,kind,j)
% Test Manager post-load callback: set every case-specific input explicitly.
names={'sv_applied','sv_mode','sv_permit','sv_fault','sv_pump','omega','torque','p1','p2','p3','T1','T2','T3','T4','CTi','CTo','ETi','ETo','Cmi','Emi','m1','m2','m3','m4','Cfi','Cfo','Efi','Efo','area_applied','area_command','app_ref','app_request','app_error','app_ff','app_i'};
if nargin==1 && strcmp(m,'names'),return;end
folder=fileparts(get_param(m,'FileName'));f=load(fullfile(folder,'fixtures.mat'));mw=get_param(m,'ModelWorkspace');
if strcmp(kind,'supervisor')
 assignin(mw,'stim',f.cases(j).stim);set_param(m,'StopTime','400');
else
 d=f.plan(j,:);n=f.nominal;A0=f.A0;
 assignin(mw,'rpm_profile',[0 3000;320 3000]);assignin(mw,'area_profile',[0 A0;320 A0]);assignin(mw,'gain_profile',[0 1;320 1]);
 assignin(mw,'appliance_ref',[0 d.ref1;230 d.ref2;320 d.ref2]);
 set_param([m '/CWFlowSource'],'mass_flow',num(n.mw_c));set_param([m '/EWFlowSource'],'mass_flow',num(n.mw_e));
 set_param([m '/CWInlet'],'reservoir_temperature',num(n.tw_c+d.sink_delta_K));set_param([m '/EWInlet'],'reservoir_temperature',num(n.tw_e));
 set_param([m '/FaultSelection'],'Value','0');set_param([m '/DemandDrop'],'Value','0');set_param([m '/ActuationSelection'],'Value','1');
 set_param([m '/RampRate'],'Value','15');set_param([m '/SpeedFloor'],'Value','2700');set_param([m '/CoordEnable'],'Value','1');
 set_param([m '/ApplianceKind'],'Value',num(d.kind));set_param([m '/ApplianceFeedback'],'Value',num(d.feedback));
 set_param(m,'StopTime','320','RelTol',num(d.RelTol),'AbsTol',num(d.RelTol/100),'MaxStep',num(d.MaxStep_s));
 % Preserve native plant equations; only omit expensive internal logging.
 set_param(m,'SimscapeLogType','none');
end
lastwarn('');
end
function s=num(x),s=sprintf('%.16g',x);end
