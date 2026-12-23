function run_p23e(root)
ref=fullfile(root,'reference');cases=readtable(fullfile(ref,'cases.csv'),'TextType','string');
nom=jsondecode(fileread(fullfile(ref,'nominal.json')));
py=readtable(fullfile(root,'evidence','python_rating.csv'),'TextType','string');
id=strrep(char(java.util.UUID.randomUUID),'-','_');folder=fullfile(root,'results',['run_' id]);mkdir(folder);
diary(fullfile(folder,'console.txt')); clean=onCleanup(@()diary('off')); %#ok<NASGU>
rtable=table();errors=0;
for k=1:height(cases)
    c=table2struct(cases(k,:));assert(abs(c.p-nom.(char(c.name)).inputs.p)<1e-5,'Wrong pressure table');
    for n=[100 400 1600]
        try
            p=readtable(fullfile(ref,sprintf('%s_%d.csv',c.name,n)));
            r=hx_rating(c,p.h_Jkg,p.T_K);save(fullfile(folder,sprintf('case_%02d_%d.mat',k,n)),'r');
            x=py(py.case_id==c.case_id&py.resolution==n,:);assert(height(x)==1);
            agreement=abs(r.Q_W-x.Q_W)<.05&&abs(r.Tr_K-x.Tr_K)<.005&&abs(r.Tw_K-x.Tw_K)<.005&&abs(r.pinch_K-x.pinch_K)<.005;
            physical=r.pinch_K>=.5&&abs(r.balance_W)<1e-6&&abs(r.UA_WK/c.ua-1)<1e-8;
            benchmark=abs(r.Q_W/c.Q_ref-1)<.001&&abs(r.Tr_K-c.Tr_ref)<.05&&abs(r.Tw_K-c.Tw_ref)<.05;
            row=table(c.case_id,c.name,n,r.Q_W,r.Tr_K,r.Tw_K,r.pinch_K,r.UA_WK,r.balance_W,agreement,physical,benchmark,"OK",...
             'VariableNames',{'case_id','name','resolution','Q_W','Tr_K','Tw_K','pinch_K','UA_WK','balance_W','python_agreement','physical','benchmark','status'});
        catch e
            errors=errors+1;fprintf(2,'%s %d: %s\n',c.case_id,n,e.message);
            row=table(c.case_id,c.name,n,NaN,NaN,NaN,NaN,NaN,NaN,false,false,false,"ERROR",...
             'VariableNames',{'case_id','name','resolution','Q_W','Tr_K','Tw_K','pinch_K','UA_WK','balance_W','python_agreement','physical','benchmark','status'});
        end
        rtable=[rtable;row]; %#ok<AGROW>
    end
    writetable(rtable,fullfile(folder,'rating.csv'));
end
f=rtable(rtable.resolution==1600,:);m=rtable(rtable.resolution==400,:);
conv=abs(f.Q_W./m.Q_W-1)<.0005&abs(f.Tr_K-m.Tr_K)<.02&abs(f.Tw_K-m.Tw_K)<.02;
writetable(table(f.case_id,conv,'VariableNames',{'case_id','converged'}),fullfile(folder,'convergence.csv'));
invalid=false(3,1);c=table2struct(cases(1,:));p=readtable(fullfile(ref,'condenser_1600.csv'));
for k=1:3
    a=c;if k==1,a.mw=0;elseif k==2,a.tw=340;else,a.ua=1e9;end
    try,hx_rating(a,p.h_Jkg,p.T_K);catch,invalid(k)=true;end
end
writetable(table(["zero flow";"reversed inlet approach";"excessive UA"],invalid,'VariableNames',{'test','rejected'}),fullfile(folder,'negative_tests.csv'));
qualified=height(rtable)==102&&errors==0&&all(rtable.python_agreement)&&all(rtable.physical)&&all(f.benchmark)&&all(conv)&&all(invalid);
summary=struct('expected_runs',102,'attempted',height(rtable),'errors',errors,'fine_reference_pass',sum(f.benchmark),'converged',sum(conv),'negative_tests_pass',sum(invalid),'steady_rating_gate',qualified,'note','Fixed-pressure software verification only; not native dynamic model or experimental validation');
fid=fopen(fullfile(folder,'summary.json'),'w');fprintf(fid,'%s',jsonencode(summary,'PrettyPrint',true));fclose(fid);
disp(summary);
diary off;zip([folder '.zip'],folder);fprintf('Upload evidence: %s.zip\n',folder);
end
