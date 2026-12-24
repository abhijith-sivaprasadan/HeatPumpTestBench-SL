function p8_isolate_evaporator(root)
% Native isolated HX, no new topology. Analytical reference mode is a control.
srcname='HP_evaporator_b013cd65';src=fullfile(root,'reference',[srcname '.slx']);
if ~isfile(src),src=fullfile(fileparts(fileparts(root)),'P2','2.5b','reference',[srcname '.slx']);end
folder=fullfile(root,'results',['isolation_' strrep(char(java.util.UUID.randomUUID),'-','_')]);mkdir(folder);
plan=readtable(fullfile(root,'plan.csv'),'TextType','string');writetable(plan,fullfile(folder,'plan.csv'));
R=table();m='';diary(fullfile(folder,'console.txt'));
try
 assert(strcmp(hashfile(src),'4d6f2f11d03d476615decf29bbc5d917401fd644b9a2cf8294fe400c9dcedeb5'),'Source hash mismatch');
 assert(~bdIsLoaded(srcname),'Close the source before running');
 for i=1:height(plan)
  d=plan(i,:);p=fullfile(folder,char(d.case_id));mkdir(p);
  status="ERROR";message="";warnings=NaN;
  try
   m=['HP_Iso_' char(d.case_id)];load_system(src);save_system(srcname,fullfile(p,[m '.slx']));if bdIsLoaded(srcname),close_system(srcname,0);end
   if ~bdIsLoaded(m),load_system(fullfile(p,[m '.slx']));end
   b=[m '/Water'];hx=[m '/HX'];w=[m '/WInlet'];
   assert(strcmp(get_param(hx,'nominal_init_TL'),'true')&&strcmp(get_param(hx,'nominal_init_2P'),'true'));
   assert(strcmp(get_param(b,'rho_parameterization_2D'),'foundation.enum.rho_parameterization_2D.rho_beta_alpha'));
   assert(strcmp(get_param(w,'reservoir_temperature_unit'),'K')&&abs(str2double(get_param(w,'reservoir_temperature'))-285.15)<1e-8);
   % Perturb the actual inlet 1 K below frozen nominal; leave nominal initial targets untouched.
   set_param(w,'reservoir_temperature','284.15');
   if d.property_mode=="reference",set_param(b,'rho_parameterization_2D','foundation.enum.rho_parameterization_2D.rho_reference');end
   mode=get_param(b,'rho_parameterization_2D');assert(endsWith(mode,char(d.enum_suffix)));
   cfg=struct('mode',mode,'water_inlet_K',str2double(get_param(w,'reservoir_temperature')),'nominal_water_T',get_param(hx,'T_in_nominal_TL'),'ref_density',get_param(b,'rho_ref_3'),'ref_T',get_param(b,'T_ref_3'),'ref_p',get_param(b,'p_ref_3'),'beta',get_param(b,'beta_const_3'),'alpha',get_param(b,'alpha_const_3'));
   write_text(fullfile(p,'contract.json'),jsonencode(cfg,'PrettyPrint',true));
   set_param(m,'StartTime','0','StopTime','120','RelTol',num(d.RelTol),'AbsTol',num(d.RelTol/100),'MaxStep',num(d.MaxStep_s),'SimscapeLogType','all','SimscapeLogName','simlog','SimscapeLogLimitData','off','SimscapeLogDecimation',1,'ReturnWorkspaceOutputs','on');
   save_system(m);lastwarn('');s=sim(m,'ReturnWorkspaceOutputs','on');warnings=numel(s.SimulationMetadata.ExecutionInfo.WarningDiagnostics);
   lg=s.get('simlog');n=lg.HX.thermal_liquid_2;
   for key={'mass','mdot_A','mdot_B','T_A','T_B','p','rho_A','rho_B'}
    k=key{1};z=n.(k).series;t=z.time;t=t(:);v=z.values;v=v(:);
    if strcmp(k,'mass'),assert(strcmp(char(string(z.unit)),'kg'));elseif startsWith(k,'mdot'),assert(strcmp(char(string(z.unit)),'kg/s'));end
    output(fullfile(p,[k '.csv']),t,v);
   end
   for key={'w_m_in','w_m_out','w_T_in','w_T_out'}
    k=key{1};z=s.get(k);output(fullfile(p,[k '.csv']),z.Time(:),z.Data(:));
   end
   status="COMPLETED";clear s lg n z;
  catch e
   message=string(e.message);write_text(fullfile(p,'error.txt'),getReport(e,'extended','hyperlinks','off'));
  end
  if ~isempty(m)&&bdIsLoaded(m),close_system(m,0);end
  if bdIsLoaded(srcname),close_system(srcname,0);end
  row=[d table(status,warnings,message)];R=[R;row];writetable(R,fullfile(folder,'cases.csv'));fprintf('%s %s\n',d.case_id,status);
 end
catch e
 write_text(fullfile(folder,'build_error.txt'),getReport(e,'extended','hyperlinks','off'));
end
completed=0;if ~isempty(R),completed=nnz(R.status=="COMPLETED");end
S=struct('source_sha256','4d6f2f11d03d476615decf29bbc5d917401fd644b9a2cf8294fe400c9dcedeb5','expected',height(plan),'attempted',height(R),'completed',completed,'qualified',false,'scope','Isolated evaporator diagnostic; reference-density case is not a correction');
write_text(fullfile(folder,'summary.json'),jsonencode(S,'PrettyPrint',true));disp(S);diary off;
zip([folder '.zip'],folder);fprintf('Upload evidence: %s.zip\n',folder);
end
function output(p,t,v)
assert(numel(t)==numel(v)&&all(isfinite(t))&&all(isfinite(v))&&all(diff(t)>=0)&&t(1)==0&&t(end)==120,'Invalid trace coverage');
f=fopen(p,'w');assert(f>=0);c=onCleanup(@()fclose(f));fprintf(f,'t_s,value\n');fprintf(f,'%.17g,%.17g\n',[t v].');
end
function h=hashfile(p)
f=fopen(p,'rb');assert(f>=0);c=onCleanup(@()fclose(f));md=java.security.MessageDigest.getInstance('SHA-256');while ~feof(f),b=fread(f,1024*1024,'*uint8');md.update(typecast(b(:),'int8'));end;h=lower(reshape(dec2hex(typecast(md.digest(),'uint8'),2).',1,[]));
end
function s=num(x),s=sprintf('%.16g',x);end
function write_text(p,s),f=fopen(p,'w');assert(f>=0);c=onCleanup(@()fclose(f));fprintf(f,'%s',char(s));end
