function tf=create_test_manager_draft()
% Draft Test Manager configuration, NOT a qualified formal test suite.
% Add assessments and input stimuli per requirements before interpreting result.
model='HeatPump_L0';root=fileparts(fileparts(mfilename('fullpath')));
load_system(fullfile(root,'models',[model '.slx']));
tf=sltest.testmanager.TestFile('HeatPump_DRAFT');
ts=createTestSuite(tf,'Draft smoke simulation - no assessment');
tc=createTestCase(ts,'simulation','Default nominal smoke only');
setProperty(tc,'Model',model);
sltest.testmanager.view;
fprintf('DRAFT only: add scenario parameter overrides and temporal assessments before running/exporting.\n');
end
