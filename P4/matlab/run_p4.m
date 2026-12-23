function run_p4(root)
% One campaign; no changes to frozen P3 models or thresholds.
repo=fileparts(root); oldpath=path; olddir=pwd;
restore=onCleanup(@()restore_env(oldpath,olddir)); %#ok<NASGU>
id=strrep(char(java.util.UUID.randomUUID),'-','_');
folder=fullfile(root,'results',['run_' id]);mkdir(folder);cd(folder);
diary(fullfile(folder,'console.txt')); logclean=onCleanup(@()diary('off')); %#ok<NASGU>
S=struct('expected_manager_cases',59,'manager_pass',0,'manager_attempted',0,...
 'classifier_expected',1250,'classifier_pass',0,'negative_control_ok',false,...
 'raw_trace_count',0,'native_comparison_ok',false,'native_refinement_ok',false,...
 'test_files_saved',false,'results_exported',false,'reports_exported',false,...
 'candidate_P4_gate',false,'scope','Standalone and hot-running MIL regression; no hardware or physical shutdown qualification');
try
 fprintf('P4 %s\n%s\n',folder,version); 
 addpath(fullfile(repo,'P3','3.2a','matlab'));
 cases=supervisor_cases(); req=readtable(fullfile(repo,'P3','3.2a','requirements.csv'),'TextType','string','VariableNamingRule','preserve');
 caseNames=req.("case");
 assert(numel(cases)==53 && height(req)==53 && isequal(string({cases.name})',caseNames));
 matrix=classifier_matrix();writetable(matrix,fullfile(folder,'classifier_matrix.csv'));
 S.classifier_pass=nnz(matrix.pass);assert(height(matrix)==1250);
 plan=readtable(fullfile(repo,'evidence','host','P3.3','attempt_02','plan.csv'),'TextType','string');
 assert(height(plan)==6 && numel(unique(plan.case_id))==6);
 ref=fullfile(repo,'P3','3.3','reference');
 sat=readtable(fullfile(ref,'saturation.csv')); steady=readtable(fullfile(ref,'superheat_target_cases.csv'),'TextType','string');
 nominal=steady(steady.case_id=="nominal",:);assert(height(nominal)==1);
 A0=str2double(strtrim(fileread(fullfile(ref,'nominal_area.txt'))));assert(isfinite(A0)&&A0>0);
 save('fixtures.mat','cases','req','plan','sat','nominal','A0');
 copyfile(fullfile(root,'matlab','p4_configure.m'),folder);
 copyfile(fullfile(root,'matlab','p4_criteria.m'),folder);
 addpath(folder);
 sup=['HP_P4Supervisor_' id(1:8)];native=['HP_P4Appliance_' id(1:8)];
 build_supervisor(sup,fullfile(folder,[sup '.slx']));
 enable_logs(sup,{'mode','permit','pump','fault'});
 % Log the actual stimulus vector to exclude stale or incorrectly selected inputs.
 ph=get_param([sup '/Stimulus'],'PortHandles');mark(ph.Outport(1),'stimulus_actual');
 save_system(sup);close_system(sup,0);
 src='HP_Appliance_92a7acfc';assert(~bdIsLoaded(src),'Close P3.3 source model first');
 % Copy the actual generated model; only instrumentation and test settings change.
 load_system(fullfile(repo,'evidence','host','P3.3','attempt_02',[src '.slx']));
 save_system(src,fullfile(folder,[native '.slx']));if bdIsLoaded(src),close_system(src,0);end
 if ~bdIsLoaded(native),load_system(fullfile(folder,[native '.slx']));end
 names=p4_configure('names');
 enable_logs(native,names);
 save_system(native);close_system(native,0);
 tf=sltest.testmanager.TestFile(fullfile(folder,'P4_Regression.mldatx'));
 old=getTestSuites(tf);ss=createTestSuite(tf,'Supervisor requirements R01-R12');ns=createTestSuite(tf,'Native hot-running appliance');
 for k=1:numel(old),remove(old(k));end
 expected=table(strings(0,1),strings(0,1),strings(0,1),'VariableNames',{'test_name','case_id','requirement'});
 for j=1:53
   n=char(req.requirement(j)+"__"+caseNames(j));
   add_case(ss,n,sup,'supervisor',j,false);
   expected=[expected;{string(n),caseNames(j),req.requirement(j)}]; %#ok<AGROW>
 end
 ids=["A01";"A02";"A03";"A03";"A04";"A05"];
 for j=1:6
   n=char(ids(j)+"__"+plan.case_id(j));add_case(ns,n,native,'native',j,false);
   expected=[expected;{string(n),plan.case_id(j),ids(j)}]; %#ok<AGROW>
 end
 writetable(expected,'test_plan.csv');saveToFile(tf);
 neg=sltest.testmanager.TestFile(fullfile(folder,'P4_CheckerNegative.mldatx'));
 old=getTestSuites(neg);nn=createTestSuite(neg,'Intentional wrong expectation');
 for k=1:numel(old),remove(old(k));end
 add_case(nn,'N01__wrong_permit',sup,'supervisor',1,true);saveToFile(neg);
 S.test_files_saved=isfile(fullfile(folder,'P4_Regression.mldatx')) && isfile(fullfile(folder,'P4_CheckerNegative.mldatx'));
 r=run(tf); nres=run(neg);
 R=collect(r);N=collect(nres);writetable(R,'manager_outcomes.csv');writetable(N,'negative_outcome.csv');
 S.manager_attempted=height(R);S.manager_pass=nnz(R.outcome=="Passed");
 S.negative_control_ok=height(N)==1 && N.test_name=="N01__wrong_permit" && N.outcome=="Failed" ...
    && isfile('N01__wrong_permit_metrics.csv') && isfile('N01__wrong_permit_trace.csv');
 if S.negative_control_ok
    a=readtable('N01__wrong_permit_metrics.csv');
    S.negative_control_ok=height(a)==1 && a.mismatch_rows==1 && a.first_mismatch_s==150 && a.input_ok==1 && a.warnings==0;
 end
 S.raw_trace_count=0;goodEvidence=true;
 for j=1:height(expected)
    n=char(expected.test_name(j)); present=isfile([n '_trace.csv']) && isfile([n '_metrics.csv']);
    S.raw_trace_count=S.raw_trace_count+present;
    if present && j<=53
       a=readtable([n '_metrics.csv']);goodEvidence=goodEvidence && height(a)==1 && a.mismatch_rows==0 && a.input_ok==1 && a.warnings==0;
    end
 end
 if S.raw_trace_count==59
    M=table();
    for j=54:59
       a=readtable(char(expected.test_name(j)+"_metrics.csv"),'TextType','string');M=[M;a]; %#ok<AGROW>
    end
    writetable(M,'native_metrics.csv');
    goodEvidence=goodEvidence && height(M)==6 && isequal(M.case_id,plan.case_id) && all(M.physical & M.digital & M.assessment & M.warnings==0);
    ea=mean([M.MAE_first(3),M.MAE_second(3)]);eb=mean([M.MAE_first(4),M.MAE_second(4)]);
    S.warm_sink_error_reduction=1-eb/ea;S.native_comparison_ok=isfinite(ea)&&ea>0&&S.warm_sink_error_reduction>=.5;
    S.refinement_SH_K=abs(M.min_SH_K(1)-M.min_SH_K(6));S.refinement_capacity_W=abs(M.mean_Qc_W(1)-M.mean_Qc_W(6));
    S.native_refinement_ok=S.refinement_SH_K<=.2 && S.refinement_capacity_W<=20;
 end
 check=outerjoin(expected,R,'Keys','test_name','MergeKeys',true,'Type','full');writetable(check,'traceability.csv');
 allNames=height(R)==height(expected) && isequal(sort(R.test_name),sort(expected.test_name));
 sltest.testmanager.exportResults(r,fullfile(folder,'P4_Regression_results.mldatx'));
 sltest.testmanager.exportResults(nres,fullfile(folder,'P4_CheckerNegative_results.mldatx'));
 S.results_exported=isfile(fullfile(folder,'P4_Regression_results.mldatx')) && isfile(fullfile(folder,'P4_CheckerNegative_results.mldatx'));
 sltest.testmanager.report(r,fullfile(folder,'P4_Regression_report.zip'),'IncludeTestResults',0);
 sltest.testmanager.report(nres,fullfile(folder,'P4_CheckerNegative_report.zip'),'IncludeTestResults',0);
 S.reports_exported=isfile(fullfile(folder,'P4_Regression_report.zip')) && isfile(fullfile(folder,'P4_CheckerNegative_report.zip'));
 S.candidate_P4_gate=allNames && S.manager_pass==59 && S.classifier_pass==1250 && S.negative_control_ok ...
   && S.raw_trace_count==59 && goodEvidence && S.native_comparison_ok && S.native_refinement_ok && S.test_files_saved && S.results_exported && S.reports_exported;
catch e
 fprintf(2,'P4 campaign error: %s\n',e.message);write_text(fullfile(folder,'campaign_error.txt'),getReport(e,'extended','hyperlinks','off'));
end
write_text(fullfile(folder,'summary.json'),jsonencode(S,'PrettyPrint',true));disp(S);
diary off;cd(root);zip([folder '.zip'],folder);fprintf('Upload evidence: %s.zip\n',folder);
end
function add_case(s,n,m,kind,j,negative)
tc=createTestCase(s,'simulation',n);setProperty(tc,'Model',m);
% Model location makes the scripts and fixtures relocatable as a bundle.
setup=sprintf('addpath(fileparts(get_param(''%s'',''FileName''))); p4_configure(''%s'',''%s'',%d);',m,m,kind,j);
setProperty(tc,'PostloadCallback',setup);
c=getCustomCriteria(tc);c.Callback=sprintf('p4_criteria(test,''%s'',''%s'',%d,%d,''%s'');',m,kind,j,negative,n);c.Enabled=true;
end
function enable_logs(m,names)
for k=1:numel(names)
 p=get_param([m '/Log_' names{k}],'PortHandles');line=get_param(p.Inport(1),'Line');src=get_param(line,'SrcPortHandle');
 while src<=0
   line=get_param(line,'LineParent');assert(line>0,'Missing logging source');src=get_param(line,'SrcPortHandle');
 end
 mark(src,names{k});
end
set_param(m,'SignalLogging','on','SignalLoggingName','logsout','ReturnWorkspaceOutputs','on');
end
function mark(p,n)
set_param(p,'DataLogging','on','DataLoggingNameMode','Custom','DataLoggingName',n,'DataLoggingDecimateData','off','DataLoggingLimitDataPoints','off');
end
function T=collect(r)
T=table(strings(0,1),strings(0,1),'VariableNames',{'test_name','outcome'});
f=getTestFileResults(r);
for i=1:numel(f)
 s=getTestSuiteResults(f(i));
 for j=1:numel(s)
  a=getTestCaseResults(s(j));
  for k=1:numel(a)
   T=[T;{string(a(k).Name),string(a(k).Outcome)}]; %#ok<AGROW>
  end
 end
end
end
function write_text(file,s),fid=fopen(file,'w');assert(fid>=0);c=onCleanup(@()fclose(fid));fprintf(fid,'%s',char(s));end %#ok<NASGU>
function restore_env(p,d),cd(d);path(p);end
