function summary=run_simulink()
root=fileparts(fileparts(mfilename('fullpath'))); addpath(root,fullfile(root,'matlab'));
model='HeatPump_L0'; target=fullfile(root,'models',[model '.slx']);
if ~isfile(target), build_l0(); else, load_system(target); end
out=fullfile(root,'results','simulink'); if ~isfolder(out), mkdir(out); end
names=["normal","no_demand","invalid_sensor","low_flow","startup_no_flow","overtemp","reset","cycling","bias","stuck","cold"];
p=hp_params(); status=strings(size(names)); notes=status; delta=nan(size(names));
for k=1:numel(names)
    try
        [t,U,x0]=hp_scenario(names(k),p(1));
        in=Simulink.SimulationInput(model);
        in=in.setVariable('hp_p',p,'Workspace',model);
        in=in.setVariable('hp_u',[t U],'Workspace',model);
        in=in.setVariable('hp_x0',x0,'Workspace',model);
        in=in.setVariable('hp_stop',t(end),'Workspace',model);
        r=sim(in); ts=r.get('hp_y'); Y=squeeze(ts.Data);
        if size(Y,1)~=numel(t) && size(Y,2)==numel(t), Y=Y.'; end
        if ~isequal(size(Y),[numel(t) 15]) || numel(ts.Time)~=numel(t) || max(abs(ts.Time(:)-t(:)))>1e-8
            error('Unexpected logging dimensions or sample times: do not interpolate silently.');
        end
        ref=hp_simulate(U,x0,p); delta(k)=max(abs(Y-ref),[],'all');
        [status(k),notes(k)]=hp_assess(names(k),t,Y,p);
        if delta(k)>1e-7, status(k)="FAIL"; notes(k)="MATLAB/Simulink equivalence mismatch"; end
        writematrix([t,Y],fullfile(out,names(k)+".csv"));
    catch e
        status(k)="ERROR"; notes(k)=string(e.message);
    end
end
summary=table(names',status',delta',notes','VariableNames',{'case_id','status','max_equivalence_delta','notes'});
writetable(summary,fullfile(out,'summary.csv')); disp(summary);
assert(~any(status=="FAIL" | status=="ERROR"),'Simulink suite not qualified.');
end
