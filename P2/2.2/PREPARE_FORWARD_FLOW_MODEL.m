% Optional: create a fresh nominal forward-flow component model with the
% tested smoothing value. This does not execute or requalify the new copy.
root=fileparts(mfilename('fullpath'));
src=fullfile(root,'reference','HP_Compressor_43a7c14c.slx');
id=strrep(char(java.util.UUID.randomUUID),'-','_');
name=['HP_ForwardFlow_' id(1:8)];
dest=fullfile(root,[name '.slx']);
copyfile(src,dest);
h=load_system(dest);m=get_param(h,'Name');
assert(strcmp(get_param([m '/R134a'],'q_rev_unit'),'Pa'),'q_rev unit mismatch');
set_param([m '/R134a'],'q_rev','1e-5');
assert(abs(str2double(get_param([m '/R134a'],'q_rev'))-1e-5)<1e-15);
save_system(m);open_system(m);
fprintf('Prepared nominal forward-flow model: %s\n',dest);
