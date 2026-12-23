% Run from extracted repository root with MATLAB. No toolbox licence bypass.
root=fileparts(mfilename('fullpath')); addpath(fullfile(root,'matlab'));
ver
run_reference();
if exist('new_system','file') && license('test','Simulink')
    run_simulink();
else
    fprintf('Simulink not available. MATLAB-only results are NOT Simulink execution.\n');
end
