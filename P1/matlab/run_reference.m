function summary=run_reference()
% Deterministic reference implementation, no Simulink licence required.
root=fileparts(fileparts(mfilename('fullpath'))); out=fullfile(root,'results','matlab_reference');
if ~isfolder(out), mkdir(out); end
names=["normal","no_demand","invalid_sensor","low_flow","startup_no_flow","overtemp","reset","cycling","bias","stuck","cold"];
p=hp_params(); status=strings(size(names)); notes=status;
for k=1:numel(names)
    [t,U,x0]=hp_scenario(names(k),p(1));
    Y=hp_simulate(U,x0,p);
    [status(k),notes(k)]=hp_assess(names(k),t,Y,p);
    writetable(array2table([t,Y],'VariableNames',{'time_s','tank_C','room_C','measured_C','mode','fault','compressor','pump','flow_kg_s','heat_W','elec_W','emitter_W','tank_loss_W','building_loss_W','balance_W','off_s'}),fullfile(out,names(k)+".csv"));
end
summary=table(names',status',notes','VariableNames',{'case_id','status','notes'});
writetable(summary,fullfile(out,'summary.csv')); disp(summary);
assert(~any(status=="FAIL"),'Reference suite failed. Inspect CSV.');
end
