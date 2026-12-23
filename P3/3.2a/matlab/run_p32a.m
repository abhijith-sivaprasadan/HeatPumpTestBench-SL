function run_p32a(root)
id=strrep(char(java.util.UUID.randomUUID),'-','_');folder=fullfile(root,'results',['run_' id]);mkdir(folder);
diary(fullfile(folder,'console.txt'));cleanup=onCleanup(@()diary('off')); %#ok<NASGU>
m=['HP_Supervisor_' id(1:8)];build_ok=false;results=table();coverage_ok=false;matrix_pass=0;legacy_ok=false;
try
    fprintf('P3.2a %s\n%s\n',folder,version);cases=supervisor_cases();
    matrix=classifier_matrix();writetable(matrix,fullfile(folder,'classifier_matrix.csv'));matrix_pass=nnz(matrix.pass);
    legacy=['HP_Legacy_' id(1:8)];build_supervisor_legacy(legacy,fullfile(folder,[legacy '.slx']));legacy_ok=true;
    build_supervisor(m,fullfile(folder,[m '.slx']));build_ok=true;open_system(m);
    mw=get_param(m,'ModelWorkspace');lw=get_param(legacy,'ModelWorkspace');
    for j=1:numel(cases)
        a=cases(j);name=string(a.name);status="ERROR";message="";mismatch=NaN;first=NaN;
        try
            assignin(mw,'stim',a.stim);s=sim(m,'ReturnWorkspaceOutputs','on');
            assignin(lw,'stim',a.stim);ls=sim(legacy,'ReturnWorkspaceOutputs','on');
            t=a.expected(:,1);Y=NaN(numel(t),4);L=Y;names={'mode','permit','pump','fault'};
            for k=1:4
                ts=s.get(names{k});tt=ts.Time(:);v=ts.Data(:);
                assert(numel(tt)==numel(v)&&all(isfinite(v))&&tt(1)==0&&tt(end)==400,'Incomplete output');
                [tt,ix]=unique(tt,'last');v=v(ix);assert(isequal(tt,t),'Unexpected output sample times');Y(:,k)=v;
                ts=ls.get(names{k});tt=ts.Time(:);v=ts.Data(:);assert(numel(tt)==numel(v)&&all(isfinite(v)),'Incomplete legacy output');[tt,ix]=unique(tt,'last');assert(isequal(tt,t),'Unexpected legacy sample times');L(:,k)=v(ix);
            end
            delta=any(Y~=a.expected(:,2:5) | L~=a.expected(:,2:5) | Y~=L,2);mismatch=nnz(delta);
            if mismatch==0,status="PASS";else,status="FAIL";first=t(find(delta,1));message="State/output trace differs";end
            T=array2table([a.stim,a.expected(:,2:5),Y,L], 'VariableNames',{'t','demand','reset','valid','flow','Tout','SH','p_high','now_s','expect_mode','expect_permit','expect_pump','expect_fault','mode','permit','pump','fault','legacy_mode','legacy_permit','legacy_pump','legacy_fault'});
            writetable(T,fullfile(folder,[a.name '.csv']));
        catch e
            message=string(e.message);write_text(fullfile(folder,[a.name '_error.txt']),getReport(e,'extended','hyperlinks','off'));
        end
        results=[results;table(name,status,mismatch,first,message)]; %#ok<AGROW>
        writetable(results,fullfile(folder,'cases.csv'));fprintf('%s %s mismatches=%g first=%g\n',name,status,mismatch,first);
    end
    % Optional structural coverage across same stimuli. Independent from functional gate.
    try
        total=[]; individual=cell(numel(cases),1);
        for j=1:numel(cases)
            assignin(mw,'stim',cases(j).stim);
            obj=cvtest(m);obj.settings.decision=1;obj.settings.condition=1;obj.settings.mcdc=1;
            data=cvsim(obj);individual{j}=data;
            if isempty(total),total=data;else,total=total+data;end
        end
        cvhtml(fullfile(folder,'coverage.html'),total);cvsave(fullfile(folder,'coverage.cvt'),total);
        coverage_ok=true;
    catch e
        write_text(fullfile(folder,'coverage_error.txt'),getReport(e,'extended','hyperlinks','off'));
        fprintf('Coverage diagnostic unavailable: %s\n',e.message);
    end
catch e
    fprintf(2,'Build/campaign error: %s\n',e.message);write_text(fullfile(folder,'build_error.txt'),getReport(e,'extended','hyperlinks','off'));
end
pass=0;if ~isempty(results),pass=nnz(results.status=="PASS");end
summary=struct('build_ok',build_ok,'expected_cases',53,'attempted',height(results),'passed',pass,'legacy_build_ok',legacy_ok,'classifier_matrix_pass',matrix_pass,'classifier_matrix_expected',1250,'functional_gate',pass==53 && matrix_pass==1250,'coverage_exported',coverage_ok,'plant_connected',false,'scope','Refactored standalone MIL and legacy equivalence; no physical shutdown qualification');
write_text(fullfile(folder,'summary.json'),jsonencode(summary,'PrettyPrint',true));disp(summary);
diary off;zip([folder '.zip'],folder);fprintf('Upload evidence: %s.zip\n',folder);
end
function write_text(file,s)
fid=fopen(file,'w');assert(fid>=0);clean=onCleanup(@()fclose(fid)); %#ok<NASGU>
fprintf(fid,'%s',char(s));
end
