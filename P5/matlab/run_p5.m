function run_p5(root,structuralOnly)
if nargin<2,structuralOnly=false;end
repo=fileparts(root);old=path;oldfolder=pwd;restore=onCleanup(@()restore_env(old,oldfolder)); %#ok<NASGU>
id=strrep(char(java.util.UUID.randomUUID),'-','_');folder=fullfile(root,'results',['run_' id]);mkdir(folder);cd(folder);
diary(fullfile(folder,'console.txt'));clean=onCleanup(@()diary('off')); %#ok<NASGU>
S=struct('expected_baseline',53,'expected_extended',112,'baseline_pass',0,'extended_pass',0,'baseline_coverage_ok',false,'augmented_coverage_ok',false,'priority_masked_conditions',0,'unexplained_mcdc_gap',NaN,'native_attempted',0,'native_completed',0,'native_interface_pass',0,'native_physical_pass',0,'native_nominal_physical_ok',false,'candidate_P5_gate',false,'scope','MIL structural coverage and synthetic fault response; no physical shutdown or hardware validation');
R=table();baseCov=[];allCov=[];
try
 fprintf('P5 %s\n%s\n',folder,version);
 addpath(fullfile(repo,'P3','3.2a','matlab'));
 b=supervisor_cases();[extra,meta]=p5_cases();assert(numel(b)==53);
 writetable(meta,fullfile(folder,'extended_plan.csv'));save(fullfile(folder,'fixtures.mat'),'b','extra','meta');
 m=['HP_P5Supervisor_' id(1:8)];build_supervisor(m,fullfile(folder,[m '.slx']));
 [G,T]=p5_guard_audit(m);writetable(G,'guard_objectives.csv');writetable(T,'guard_truth_table.csv');S.priority_masked_conditions=nnz(G.false_masked);
 mw=get_param(m,'ModelWorkspace');names={'mode','permit','pump','fault'};
 cases=[b extra];
 for j=1:numel(cases)
  a=cases(j);case_id=string(a.name);group="baseline";if j>53,group=meta.kind(j-53);end
  status="ERROR";message="";mismatch_rows=NaN;first_mismatch_s=NaN;warnings=NaN;
  try
   assignin(mw,'stim',a.stim);obj=cvtest(m,a.name);obj.settings.decision=1;obj.settings.condition=1;obj.settings.mcdc=1;
   [data,s]=cvsim(obj,struct('ReturnWorkspaceOutputs','on'));if ~isa(s,'Simulink.SimulationOutput'),error('Coverage did not return SimulationOutput');end
   Y=zeros(401,4);t=a.expected(:,1);
   for k=1:4
    ts=s.get(names{k});[tt,ix]=unique(ts.Time(:),'last');v=ts.Data(:);assert(isequal(tt,t)&&all(isfinite(v))&&numel(v)==numel(ts.Time));Y(:,k)=v(ix);
   end
   warnings=numel(s.SimulationMetadata.ExecutionInfo.WarningDiagnostics);
   delta=any(Y~=a.expected(:,2:5),2);mismatch_rows=nnz(delta);if any(delta),first_mismatch_s=t(find(delta,1));end
   truth=a.stim(:,2:9);
   if j>53
    d=meta(j-53,:);if d.truth_column>0,truth(t>=d.event_s,d.truth_column-1)=d.truth_value;end
   end
   writetable(array2table([a.stim,truth,a.expected(:,2:5),Y], 'VariableNames',{'t','demand','reset','valid','flow','Tout','SH','p_high','now_s','true_demand','true_reset','true_valid','true_flow','true_Tout','true_SH','true_p_high','true_now_s','expect_mode','expect_permit','expect_pump','expect_fault','mode','permit','pump','fault'}),fullfile(folder,[a.name '_trace.csv']));
   if mismatch_rows==0&&warnings==0,status="PASS";else,status="FAIL";end
   % Include all completed coverage data, even when functional test fails.
   if isempty(allCov),allCov=data;else,allCov=allCov+data;end
   if j<=53,if isempty(baseCov),baseCov=data;else,baseCov=baseCov+data;end,end
  catch e
   message=string(e.message);write_text(fullfile(folder,[a.name '_error.txt']),getReport(e,'extended','hyperlinks','off'));
  end
  R=[R;table(case_id,group,status,message,mismatch_rows,first_mismatch_s,warnings)];writetable(R,'cases.csv');
  fprintf('%03d/%03d %s %s\n',j,numel(cases),case_id,status);
  if j==1&&status=="ERROR",error('First coverage simulation failed: %s',char(message));end
  if j==53&&~isempty(baseCov),cvhtml('baseline_coverage.html',baseCov,'-sRT=0');cvsave('baseline_coverage.cvt',baseCov);end
 end
 S.baseline_pass=nnz(R.status=="PASS" & R.group=="baseline");S.extended_pass=nnz(R.status=="PASS" & R.group~="baseline");
 cvhtml('augmented_coverage.html',allCov,'-sRT=0');cvsave('augmented_coverage.cvt',allCov);
 C=table();
 for stage=["baseline","augmented"]
  if stage=="baseline",d=baseCov;else,d=allCov;end
  for component=["Supervisor","SafetyClassifier"]
   target=[m '/' char(component)];dc=decisioninfo(d,target);cc=conditioninfo(d,target);mc=mcdcinfo(d,target);
   assert(numel(dc)==2&&numel(cc)==2&&numel(mc)==2);
   C=[C;table(stage,component,dc(1),dc(2),cc(1),cc(2),mc(1),mc(2),'VariableNames',{'stage','component','decision_hit','decision_total','condition_hit','condition_total','mcdc_hit','mcdc_total'})];
  end
 end
 writetable(C,'coverage_counts.csv');
 S.baseline_coverage_ok=isequal(C{1,3:8},[33 33 44 58 15 29])&&isequal(C{2,3:8},[7 7 10 10 5 5]);
 S.augmented_coverage_ok=isequal(C{3,3:8},[33 33 44 58 15 29])&&isequal(C{4,3:8},[7 7 10 10 5 5]);
 S.unexplained_mcdc_gap=C.mcdc_total(3)-C.mcdc_hit(3)-S.priority_masked_conditions;
 S.known_blind_spots=nnz(R.group=="known_blind_spot" & R.status=="PASS");
 S.known_one_tick_exposure=nnz(R.group=="known_one_tick_exposure" & R.status=="PASS");
catch e
 fprintf(2,'Structural campaign error: %s\n',e.message);write_text('structural_error.txt',getReport(e,'extended','hyperlinks','off'));
end
S.structural_gate=S.baseline_pass==53 && S.extended_pass==112 && S.baseline_coverage_ok && S.augmented_coverage_ok && S.unexplained_mcdc_gap==0;
S.structural_only=structuralOnly;
% Native fault campaign separate; physical screens may flag and remain visible.
if ~structuralOnly
try
 N=p5_native(repo,folder,id);
 S.native_attempted=height(N);S.native_completed=nnz(N.completed);S.native_interface_pass=nnz(N.interface_ok);S.native_physical_pass=nnz(N.physical_ok);S.native_nominal_physical_ok=height(N)==7&&N.physical_ok(1);
catch e
 fprintf(2,'Native campaign error: %s\n',e.message);write_text('native_error.txt',getReport(e,'extended','hyperlinks','off'));
end
end
S.candidate_P5_gate=S.structural_gate && S.native_attempted==7 && S.native_completed==7 && S.native_interface_pass==7 && S.native_nominal_physical_ok;
write_text('summary.json',jsonencode(S,'PrettyPrint',true));disp(S);diary off;cd(root);zip([folder '.zip'],folder);fprintf('Upload evidence: %s.zip\n',folder);
end
function write_text(file,s),fid=fopen(file,'w');assert(fid>=0);c=onCleanup(@()fclose(fid));fprintf(fid,'%s',char(s));end %#ok<NASGU>
function restore_env(p,d),cd(d);path(p);end
