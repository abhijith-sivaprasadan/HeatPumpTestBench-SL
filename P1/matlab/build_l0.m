function model=build_l0()
% Generates actual SLX on a licensed MATLAB host; unexecuted in authoring environment.
root=fileparts(fileparts(mfilename('fullpath'))); model='HeatPump_L0';
target=fullfile(root,'models',[model '.slx']);
if bdIsLoaded(model), close_system(model,0); end
if isfile(target), error('Existing model %s; archive or move it first.',target); end
load_system('simulink'); new_system(model);
add_block('simulink/Sources/From Workspace',[model '/Scenario'], ...
    'VariableName','hp_u','Interpolate','off','SampleTime','hp_p(1)','Position',[35 90 145 120]);
add_block('simulink/Discrete/Unit Delay',[model '/State'], ...
    'InitialCondition','hp_x0','SampleTime','hp_p(1)','Position',[75 178 140 218]);
add_block('simulink/Sources/Constant',[model '/Parameters'], ...
    'Value','hp_p','Position',[60 255 140 285]);
add_block('simulink/User-Defined Functions/MATLAB Function',[model '/Step'], ...
    'Position',[230 92 370 234]);
r=sfroot; c=r.find('-isa','Stateflow.EMChart','Path',[model '/Step']);
c.Script=sprintf('function [xn,y]=step(u,x,p)\n%%#codegen\n[xn,y]=hp_step(x,u,p);\nend\n');
add_block('simulink/Sinks/To Workspace',[model '/Log'], ...
    'VariableName','hp_y','SaveFormat','Timeseries','Position',[450 155 540 190]);
add_line(model,'Scenario/1','Step/1','autorouting','on');
add_line(model,'State/1','Step/2','autorouting','on');
add_line(model,'Parameters/1','Step/3','autorouting','on');
add_line(model,'Step/1','State/1','autorouting','on');
add_line(model,'Step/2','Log/1','autorouting','on');
set_param(model,'SolverType','Fixed-step','Solver','FixedStepDiscrete','FixedStep','hp_p(1)', ...
    'StopTime','hp_stop','ReturnWorkspaceOutputs','on');
% Default workspace parameters permit interactive opening/running.
mw=get_param(model,'ModelWorkspace'); p=hp_params();
[t,U,x0]=hp_scenario('normal',p(1));
assignin(mw,'hp_p',p); assignin(mw,'hp_u',[t U]); assignin(mw,'hp_x0',x0);
assignin(mw,'hp_stop',t(end));
save_system(model,target);
fprintf('Generated %s\n',target);
end
