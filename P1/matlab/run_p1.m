function run_p1(root)
% Fail-closed qualification. Each attempt writes a new evidence directory.
base=fullfile(root,'results','p1_host'); if ~isfolder(base), mkdir(base); end
runDir=tempname(base); mkdir(runDir); diary(fullfile(runDir,'console.log')); d=onCleanup(@() finish_evidence(runDir,base));
fprintf('P1 evidence: %s\n',runDir); disp(version); disp(computer); ver
status=repmat("NOT_RUN",7,1); name=["comparator";"matlab_reference";"continuum";"simulink_license";"model_compile";"simulink_equivalence";"overall"];
model=''; active=1; savegates();
try
    hp_p1_selftest(); status(1)="PASS"; savegates(); active=2;
    p=hp_params(); expected=readtable(fullfile(root,'p1','golden','expected.csv'),'TextType','string');
    assert(height(expected)==11 && numel(unique(expected.case_id))==11,'Invalid expected cases.');
    assert(sum(expected.status=="PASS")==8 && sum(expected.status=="OBSERVED")==3,'Unexpected verdict inventory.');
    verdicts=strings(11,1);
    for k=1:height(expected)
        id=expected.case_id(k); [t,U,x0]=hp_scenario(id,p(1)); ref=hp_simulate(U,x0,p);
        G=readmatrix(fullfile(root,'p1','golden',id+".csv"),'NumHeaderLines',1);
        [ok,detail]=hp_p1_compare([t,ref],G); writetable(detail,fullfile(runDir,id+"_matlab_vs_python.csv"));
        writematrix([t,ref],fullfile(runDir,id+"_matlab.csv"));
        [verdicts(k),notes]=hp_assess(id,t,ref,p); fprintf('%s MATLAB: %s (%s)\n',id,verdicts(k),notes);
        assert(ok && verdicts(k)==expected.status(k),'Reference mismatch: %s',id);
    end
    status(2)="PASS"; savegates(); active=3;
    study=hp_p1_continuum(); writetable(study,fullfile(runDir,'continuum.csv')); status(3)="PASS"; savegates(); active=4;
    try
        load_system('simulink');
    catch ME
        status(4)="BLOCKED"; savegates(); rethrow(ME);
    end
    status(4)="PASS"; savegates(); active=5;
    model=build_p1_model(runDir); status(5)="PASS"; savegates(); active=6;
    for k=1:height(expected)
        id=expected.case_id(k); [t,U,x0]=hp_scenario(id,p(1)); ref=hp_simulate(U,x0,p);
        in=Simulink.SimulationInput(model);
        in=in.setVariable('hp_p',p(:),'Workspace',model);
        in=in.setVariable('hp_u',[t U],'Workspace',model);
        in=in.setVariable('hp_x0',x0(:),'Workspace',model);
        in=in.setVariable('hp_stop',t(end),'Workspace',model);
        result=sim(in); Y=hp_p1_log(result.get('hp_y'),t);
        [ok,detail]=hp_p1_compare([t,Y],[t,ref]); writetable(detail,fullfile(runDir,id+"_simulink_vs_matlab.csv"));
        G=readmatrix(fullfile(root,'p1','golden',id+".csv"),'NumHeaderLines',1);
        [okG,detailG]=hp_p1_compare([t,Y],G); writetable(detailG,fullfile(runDir,id+"_simulink_vs_python.csv"));
        writematrix([t,Y],fullfile(runDir,id+"_simulink.csv"));
        [verdict,notes]=hp_assess(id,t,Y,p); fprintf('%s Simulink: %s (%s)\n',id,verdict,notes);
        assert(ok && okG && verdict==expected.status(k),'Simulink mismatch: %s',id);
    end
    status(6)="PASS"; status(7)="PASS"; savegates(); close_system(model,0); fprintf('P1 PASSED: %s\n',runDir);
catch e
    if status(active)~="BLOCKED", status(active)="FAIL"; end
    if status(active)=="BLOCKED", status(7)="BLOCKED"; else, status(7)="FAIL"; end
    savegates(); fprintf(2,'%s\n',getReport(e,'extended')); rethrow(e);
end
    function savegates()
        writetable(table(name,status),fullfile(runDir,'gates.csv'));
    end
end

function finish_evidence(runDir,base)
diary('off');
[~,folder]=fileparts(runDir);
try
    zip(fullfile(base,[folder '.zip']),folder,base);
    fprintf('Evidence archive: %s\n',fullfile(base,[folder '.zip']));
catch e
    warning('HP:P1:Archive','Evidence directory preserved; zip failed: %s',e.message);
end
end
