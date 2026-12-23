function model=build_p1_model(runDir)
% Fresh model every run; never reuse an old SLX or overwrite user models.
model='HeatPump_L0_P1';
assert(~bdIsLoaded(model),'Close existing HeatPump_L0_P1 model first.');
load_system('simulink'); new_system(model);
cleanup=onCleanup(@() close_if_unsaved(model));
add_block('simulink/Sources/From Workspace',[model '/Scenario'], ...
 'VariableName','hp_u','Interpolate','off','OutputAfterFinalValue','Holding final value','SampleTime','hp_p(1)','Position',[35 90 145 120]);
add_block('simulink/Discrete/Unit Delay',[model '/State'], ...
 'InitialCondition','hp_x0','SampleTime','hp_p(1)','Position',[65 178 140 218]);
add_block('simulink/Sources/Constant',[model '/Parameters'], ...
 'Value','hp_p','Position',[60 255 140 285]);
add_block('simulink/User-Defined Functions/MATLAB Function',[model '/Step'], ...
 'Position',[230 92 370 234]);
r=sfroot; c=r.find('-isa','Stateflow.EMChart','Path',[model '/Step']);
assert(numel(c)==1,'Expected one MATLAB Function chart.');
c.Script=sprintf('function [xn,y]=step(u,x,p)\n%%#codegen\n[a,b]=hp_step(reshape(x,1,6),reshape(u,1,10),reshape(p,1,18));\nxn=reshape(a,6,1);\ny=reshape(b,15,1);\nend\n');
add_block('simulink/Sinks/To Workspace',[model '/Log'], ...
 'VariableName','hp_y','SaveFormat','Timeseries','Position',[450 155 540 190]);
add_line(model,'Scenario/1','Step/1','autorouting','on');
add_line(model,'State/1','Step/2','autorouting','on');
add_line(model,'Parameters/1','Step/3','autorouting','on');
add_line(model,'Step/1','State/1','autorouting','on');
add_line(model,'Step/2','Log/1','autorouting','on');
set_param(model,'SolverType','Fixed-step','Solver','FixedStepDiscrete','FixedStep','hp_p(1)', ...
 'StartTime','0','StopTime','hp_stop','ReturnWorkspaceOutputs','on','AlgebraicLoopMsg','error');
mw=get_param(model,'ModelWorkspace'); p=hp_params(); [t,U,x0]=hp_scenario('normal',p(1));
assignin(mw,'hp_p',p(:)); assignin(mw,'hp_u',[t U]); assignin(mw,'hp_x0',x0(:)); assignin(mw,'hp_stop',t(end));
save_system(model,fullfile(runDir,[model '.slx']));
set_param(model,'SimulationCommand','update');
end
function close_if_unsaved(model)
if bdIsLoaded(model) && isempty(get_param(model,'FileName')), close_system(model,0); end
end
