% Read-only extraction from the existing P8 refinement archive; no sim().
root=fileparts(mfilename('fullpath'));
source=uigetdir(pwd,'Select extracted run_93f5856f_a00f_4ca2_ac84_01c6e83d4163 folder');
if isequal(source,0), error('No folder selected'); end
p8_native_mass(root,source);
