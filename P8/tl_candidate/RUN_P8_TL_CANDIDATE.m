root=fileparts(mfilename('fullpath'));
addpath(root);
if ~isfolder(fullfile(root,'reference')),root=fileparts(root);end
addpath(fullfile(root,'matlab'));
run_p8_tl_candidate(root,true,true);
