% Authoritative Phase 1 qualification entry point. Run from extracted root.
root=fileparts(mfilename('fullpath')); addpath(fullfile(root,'matlab'));
run_p1(root);
