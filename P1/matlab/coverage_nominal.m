function coverage_nominal()
% Nominal smoke coverage only; does not qualify fault logic or Stateflow.
root=fileparts(fileparts(mfilename('fullpath'))); model='HeatPump_L0';
load_system(fullfile(root,'models',[model '.slx']));
testObj=cvtest(model);
testObj.settings.decision=1;testObj.settings.condition=1;testObj.settings.mcdc=1;
[cov,~]=cvsim(testObj);
out=fullfile(root,'results','coverage_nominal.html'); cvhtml(out,cov);
fprintf('Nominal structural coverage only: %s\n',out);
end
