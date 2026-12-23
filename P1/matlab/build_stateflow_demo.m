function model=build_stateflow_demo()
% Standalone chart demonstration. Not integrated or equivalent to hp_step.
% All times illustrative. Input order: demand, flowOK, critical, reset.
root=fileparts(fileparts(mfilename('fullpath'))); model='HeatPump_Stateflow';
target=fullfile(root,'models',[model '.slx']);
if isfile(target), error('Archive existing model before regeneration'); end
if bdIsLoaded(model), close_system(model,0); end
new_system(model); load_system('sflib');
add_block('sflib/Chart',[model '/Controller'],'Position',[200 130 400 320]);
rt=sfroot; c=rt.find('-isa','Stateflow.Chart','Path',[model '/Controller']);
c.ActionLanguage='MATLAB'; c.ChartUpdate='DISCRETE'; c.SampleTime='1';
inputs={'demand','flowOK','critical','reset'}; outputs={'mode','compressor','pump'};
for k=1:numel(inputs)
 d=Stateflow.Data(c);d.Name=inputs{k};d.Scope='Input';d.Port=k;d.DataType='double';
 add_block('simulink/Sources/Constant',[model '/' inputs{k}],'Value',num2str(double(k<=2)), ...
     'Position',[35 90+55*k 100 115+55*k]);
end
for k=1:numel(outputs)
 d=Stateflow.Data(c);d.Name=outputs{k};d.Scope='Output';d.Port=k;d.DataType='double';
 add_block('simulink/Sinks/Out1',[model '/' outputs{k}],'Position',[480 130+55*k 510 145+55*k]);
end
names={'Standby','Precheck','Heating','Lockout','Postrun'};
positions={[40 30 130 75],[250 30 130 75],[250 160 130 75],[40 160 130 75],[250 290 130 75]};
m=[0 1 2 3 4]; pump=[0 1 1 0 1]; comp=[0 0 1 0 0];
for k=1:5
 s(k)=Stateflow.State(c);s(k).Position=positions{k}; %#ok<AGROW>
 s(k).LabelString=sprintf('%s\nentry:\nmode=%d; compressor=%d; pump=%d;',names{k},m(k),comp(k),pump(k));
end
d=Stateflow.Transition(c);d.Destination=s(1);d.DestinationOClock=0;
d.SourceEndpoint=d.DestinationEndpoint-[0 25];d.Midpoint=d.DestinationEndpoint-[0 12];
edge(c,s(1),s(2),'[~critical && demand && after(120,sec)]');
edge(c,s(1),s(4),'[critical]');
edge(c,s(2),s(3),'[~critical && demand && flowOK && after(30,sec)]');
edge(c,s(2),s(1),'[~critical && ~demand]');
edge(c,s(2),s(4),'[critical || (demand && ~flowOK && after(30,sec))]');
edge(c,s(3),s(4),'[critical || ~flowOK]');
edge(c,s(3),s(5),'[~critical && flowOK && ~demand && after(60,sec)]');
edge(c,s(5),s(1),'[~critical && after(20,sec)]');
edge(c,s(5),s(4),'[critical]');
edge(c,s(4),s(1),'[~critical && flowOK && reset]');
for k=1:numel(inputs),add_line(model,[inputs{k} '/1'],sprintf('Controller/%d',k));end
for k=1:numel(outputs),add_line(model,sprintf('Controller/%d',k),[outputs{k} '/1']);end
set_param(model,'SolverType','Fixed-step','Solver','FixedStepDiscrete','FixedStep','1','StopTime','300');
save_system(model,target);
end
function edge(c,a,b,label)
 t=Stateflow.Transition(c);t.Source=a;t.Destination=b;t.LabelString=label;
end
