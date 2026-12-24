function p8_native_mass(root,source)
% No model changes, no solver execution. Preserve order and duplicate timestamps.
M=jsondecode(fileread(fullfile(root,'input_manifest.json')));
assert(isfile(fullfile(source,'summary.json')),'Select the extracted run folder, not its parent');
out=fullfile(root,'results',['native_mass_' strrep(char(java.util.UUID.randomUUID),'-','_')]);mkdir(out);
cases={'nominal_tol_tight','nominal_step_tight','nominal_both_tight'};
parts={'Condenser','Evaporator'}; sides={'two_phase_fluid_1','thermal_liquid_2'};
tags={'c_ref','c_water';'e_ref','e_water'};
status=struct('version',version,'expected_cases',3,'completed_cases',0,'no_simulation',true,'error','');
try
 for j=1:numel(M)
  f=fullfile(source,M(j).path);assert(isfile(f),'Missing input %s',M(j).path);
  assert(strcmp(hashfile(f),M(j).sha256),'Input SHA mismatch: %s',M(j).path);
 end
 copyfile(fullfile(root,'input_manifest.json'),fullfile(out,'input_manifest.json'));
 for i=1:numel(cases)
  p=fullfile(out,cases{i});mkdir(p);
  q=load(fullfile(source,cases{i},'raw.mat'),'s');
  assert(isa(q.s,'Simulink.SimulationOutput'),'Unexpected raw MATLAB object');
  lg=q.s.get('simlog');
  rows=cell(0,7);
  for h=1:2
   for k=1:2
    node=lg.(parts{h}).(sides{k});tag=tags{h,k};ids=cellstr(string(childIds(node)));
    for v={'mass','mdot_A','mdot_B'}
     key=v{1};assert(any(strcmp(ids,key)),'Required node missing: %s',key);
     z=node.(key).series;t=z.time;t=t(:);x=z.values;x=x(:);
     expected='kg/s';if strcmp(key,'mass'),expected='kg';end
     assert(strcmp(char(string(z.unit)),expected),'Unexpected native unit');
     assert(numel(t)==numel(x)&&all(isfinite(t))&&all(isfinite(x))&&all(diff(t)>=0)&&t(1)==0&&t(end)==420,'Invalid native coverage');
     fn=[tag '_' key '.csv'];writecsv(fullfile(p,fn),[t x],{'t_s','value'});
     rows(end+1,:)={tag,key,expected,numel(t),sum(diff(t)==0),t(1),t(end)}; %#ok<AGROW>
    end
    % Discover every subcomponent child without inferring inaccessible state values.
    f=fopen(fullfile(p,[tag '_children.txt']),'w');assert(f>=0);fprintf(f,'%s\n',ids{:});fclose(f);
    if k==2
     for v={'p','T_A','T_B','rho_A','rho_B'}
      key=v{1};if ~any(strcmp(ids,key)),continue;end
      z=node.(key).series;t=z.time;t=t(:);x=z.values;x=x(:);
      assert(numel(t)==numel(x)&&all(isfinite(t))&&all(isfinite(x))&&all(diff(t)>=0));
      writecsv(fullfile(p,[tag '_' key '.csv']),[t x],{'t_s','value'});
      rows(end+1,:)={tag,key,char(string(z.unit)),numel(t),sum(diff(t)==0),t(1),t(end)}; %#ok<AGROW>
     end
    end
   end
  end
  writetable(cell2table(rows,'VariableNames',{'volume','signal','unit','rows','duplicate_intervals','start_s','end_s'}),fullfile(p,'inventory.csv'));
  status.completed_cases=i;clear q lg node z;
  fprintf('Exported native series: %s\n',cases{i});
 end
catch e
 status.error=e.message;write_text(fullfile(out,'error.txt'),getReport(e,'extended','hyperlinks','off'));
end
write_text(fullfile(out,'summary.json'),jsonencode(status,'PrettyPrint',true));disp(status);
zip([out '.zip'],out);fprintf('Upload evidence: %s.zip\n',out);
end
function h=hashfile(p)
f=fopen(p,'rb');assert(f>=0);c=onCleanup(@()fclose(f));
md=java.security.MessageDigest.getInstance('SHA-256');
while ~feof(f),b=fread(f,1024*1024,'*uint8');md.update(typecast(b(:),'int8'));end
h=lower(reshape(dec2hex(typecast(md.digest(),'uint8'),2).',1,[]));
end
function writecsv(p,d,names)
f=fopen(p,'w');assert(f>=0);c=onCleanup(@()fclose(f));
fprintf(f,'%s\n',strjoin(names,','));fprintf(f,'%.17g,%.17g\n',d.');
end
function write_text(p,s)
f=fopen(p,'w');assert(f>=0);c=onCleanup(@()fclose(f));fprintf(f,'%s',char(s));
end
