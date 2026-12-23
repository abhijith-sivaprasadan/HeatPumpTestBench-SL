function build_supervisor_legacy(m,target)
% Standalone MIL logic. Permit is a request, never proof of safe plant stop.
load_system('simulink');load_system('sflib');new_system(m);
add_block('sflib/Chart',[m '/Supervisor'],'Position',[340 70 575 350]);
rt=sfroot;c=rt.find('-isa','Stateflow.Chart','Path',[m '/Supervisor']);assert(numel(c)==1);
c.ActionLanguage='MATLAB';c.ChartUpdate='DISCRETE';c.SampleTime='1';
inputs={'demand','reset','valid','flow','Tout','SH','p_high','now_s'};
outputs={'mode','permit','pump','fault'};
for k=1:numel(inputs)
    d=Stateflow.Data(c);d.Name=inputs{k};d.Scope='Input';d.Port=k;d.DataType='double';
end
for k=1:numel(outputs)
    d=Stateflow.Data(c);d.Name=outputs{k};d.Scope='Output';d.Port=k;d.DataType='double';
end
for n={'earliest','enter_t','reset_armed'}
    d=Stateflow.Data(c);d.Name=n{1};d.Scope='Local';d.DataType='double';d.Props.InitialValue='0';
end
names={'Standby','Precheck','Heating','FaultLatched','Postrun'};
positions={[40 80 155 100],[310 80 155 100],[570 80 155 100],[310 330 185 155],[570 330 155 100]};
codes=[0 1 2 3 4];per=[0 0 1 0 0];pump=[0 1 1 0 1];
for k=1:5
    st(k)=Stateflow.State(c);st(k).Position=positions{k}; %#ok<AGROW>
    lab=sprintf('%s\nentry:\nmode=%d; permit=%d; pump=%d; enter_t=now_s;',names{k},codes(k),per(k),pump(k));
    if k==4
        lab=[lab sprintf('\nreset_armed=0;\nduring:\nif reset==0\n reset_armed=1;\nelse\n reset_armed=0;\nend')];
    end
    st(k).LabelString=lab;
end
d=Stateflow.Transition(c);d.Destination=st(1);d.DestinationOClock=0;
d.SourceEndpoint=d.DestinationEndpoint-[0 25];d.Midpoint=d.DestinationEndpoint-[0 12];
d.LabelString='{earliest=120; fault=0;}';
% Mutually exclusive priorities for simultaneous critical inputs. Input valid
% also means the upstream sensor diagnostics are healthy; range tests below
% explicitly reject NaN/Inf. Thresholds synthetic, not appliance ratings.
bad='(valid~=1 || ~isfinite(flow) || ~isfinite(Tout) || ~isfinite(SH) || ~isfinite(p_high))';
hot=['(~' bad ' && Tout>=328.15)'];
press=['(~' bad ' && Tout<328.15 && p_high>=1200000)'];
safe=['(~' bad ' && Tout<328.15 && p_high<1200000)'];
for k=[1 2 3 5]
    edge(c,st(k),st(4),bad,'fault=1;');
    edge(c,st(k),st(4),hot,'fault=2;');
    edge(c,st(k),st(4),press,'fault=5;');
end
edge(c,st(1),st(2),[safe ' && demand==1 && now_s>=earliest'],'');
edge(c,st(2),st(1),[safe ' && demand==0'],'');
edge(c,st(2),st(3),[safe ' && demand==1 && now_s-enter_t>=30 && flow>=.30'],'');
edge(c,st(2),st(4),[safe ' && demand==1 && now_s-enter_t>=30 && flow<.30'],'fault=4;');
edge(c,st(3),st(4),[safe ' && flow<.30'],'fault=3;');
edge(c,st(3),st(4),[safe ' && flow>=.30 && SH<3'],'fault=6;');
edge(c,st(3),st(5),[safe ' && flow>=.30 && SH>=3 && demand==0'],'earliest=now_s+120;');
edge(c,st(5),st(1),[safe ' && now_s-enter_t>=20'],'');
edge(c,st(4),st(1),[safe ' && flow>=.30 && SH>=3 && reset==1 && reset_armed==1'],'fault=0; earliest=now_s+120;');
% Matrix workspace input: time + eight signals. Every case uses fixed grid.
add_block('simulink/Sources/From Workspace',[m '/Stimulus'],'VariableName','stim','SampleTime','1','Interpolate','off','OutputAfterFinalValue','Holding final value','Position',[30 150 120 190]);
add_block('simulink/Signal Routing/Demux',[m '/Demux'],'Outputs','8','Position',[180 65 185 370]);
add_line(m,'Stimulus/1','Demux/1','autorouting','on');
for k=1:8
    if ismember(k,4:7),continue;end
    add_line(m,sprintf('Demux/%d',k),sprintf('Supervisor/%d',k),'autorouting','on');
end
% Inject an actual NaN after the workspace source: avoids source rejection.
% -999 K is a reserved test sentinel, not a physical sensor reading.
add_block('simulink/Sources/Constant',[m '/NaN_injection'],'Value','NaN','Position',[210 393 260 423]);
add_block('simulink/Signal Routing/Switch',[m '/Temperature_fault_injection'],'Threshold','-900','Criteria','u2 >= Threshold','Position',[275 225 305 275]);
add_line(m,'Demux/5','Temperature_fault_injection/1','autorouting','on');
add_line(m,'Demux/5','Temperature_fault_injection/2','autorouting','on');
add_line(m,'NaN_injection/1','Temperature_fault_injection/3','autorouting','on');
add_line(m,'Temperature_fault_injection/1','Supervisor/5','autorouting','on');
% Additional test-only NaN injectors. Raw sentinel -999 is reserved in these
% synthetic stimuli. No controller code or thresholds changed.
for k=[4 6 7]
    tag=sprintf('Nonfinite_injection_%d',k);
    y=80+55*k;
    add_block('simulink/Signal Routing/Switch',[m '/' tag],'Threshold','-900','Criteria','u2 >= Threshold','Position',[275 y 305 y+30]);
    add_line(m,sprintf('Demux/%d',k),[tag '/1'],'autorouting','on');
    add_line(m,sprintf('Demux/%d',k),[tag '/2'],'autorouting','on');
    add_line(m,'NaN_injection/1',[tag '/3'],'autorouting','on');
    add_line(m,[tag '/1'],sprintf('Supervisor/%d',k),'autorouting','on');
end

for k=1:4
    b=['Log_' outputs{k}];y=70+65*k;
    add_block('simulink/Sinks/To Workspace',[m '/' b],'VariableName',outputs{k},'SaveFormat','Timeseries','Position',[680 y 790 y+30]);
    add_line(m,sprintf('Supervisor/%d',k),[b '/1'],'autorouting','on');
end
set_param(m,'SolverType','Fixed-step','Solver','FixedStepDiscrete','FixedStep','1','StopTime','400','ReturnWorkspaceOutputs','on');
mw=get_param(m,'ModelWorkspace');t=(0:400)';assignin(mw,'stim',[t,ones(size(t)),zeros(size(t)),ones(size(t)),.383*ones(size(t)),308.15*ones(size(t)),5.454*ones(size(t)),1.02e6*ones(size(t)),t]);
save_system(m,target);
end
function edge(c,a,b,guard,action)
tr=Stateflow.Transition(c);tr.Source=a;tr.Destination=b;
tr.LabelString=['[' guard ']'];
if ~isempty(action),tr.LabelString=[tr.LabelString '{' action '}'];end
end
