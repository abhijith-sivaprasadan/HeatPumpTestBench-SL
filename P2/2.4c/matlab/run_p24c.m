function run_p24c(root)
ref=fullfile(root,'reference');nom=jsondecode(fileread(fullfile(ref,'valve_nominal.json')));
archived=readtable(fullfile(root,'evidence','p24b_qualification.csv'),'TextType','string');
cases=readtable(fullfile(ref,'native_plan.csv'),'TextType','string');
id=strrep(char(java.util.UUID.randomUUID),'-','_');folder=fullfile(root,'results',['run_' id]);mkdir(folder);
m=['HP_Valve_' id(1:8)];diary(fullfile(folder,'console.txt'));clean=onCleanup(@()diary('off')); %#ok<NASGU>
r=table();checks=table();
try
    src=dir(fullfile(ref,'HP_Valve_*.slx'));assert(isscalar(src));
    path=fullfile(folder,[m '.slx']);copyfile(fullfile(src.folder,src.name),path);load_system(path);
    assert(endsWith(get_param([m '/Valve'],'pressure_loss_model'),'.Bernoulli'));
    apply_case(m,cases(1,:),nom);open_system(m);
    for k=1:height(cases)
        a=cases(k,:);cid=char(a.case_id);
        try
            apply_case(m,a,nom);s=sim(m,'ReturnWorkspaceOutputs','on');
            save(fullfile(folder,[cid '_raw.mat']),'s','-v7.3');
            row=assess(s,a);
        catch e
            row=empty_row(a);row.status="ERROR";row.message=string(e.message);
            write_text(fullfile(folder,[cid '_error.txt']),getReport(e,'extended','hyperlinks','off'));
        end
        r=[r;row]; %#ok<AGROW>
        writetable(r,fullfile(folder,'qualification.csv'));
        fprintf('%s %s %s flow=%.6f kg/s residual=%.5f W %s\n',cid,a.stage,row.status,row.mdot_in,row.energy_residual_W,row.message);
    end
    apply_case(m,cases(1,:),nom);save_system(m);
    % Check replay of previously executed points without modifying the gate.
    checks=[checks;compare(archived(1,:),r(13,:),"archived replay");compare(archived(9,:),r(15,:),"archived replay")];
    % Compare adjacent medium/fine smoothing values, then fine solver and sink.
    pairs=[1 14;9 16;1 17;9 18;1 19;1 20;9 21;9 22];
    for k=1:size(pairs,1)
        i=pairs(k,1);j=pairs(k,2);
        checks=[checks;compare(r(i,:),r(j,:),cases.stage(j))]; %#ok<AGROW>
    end
    % Record old-coarse to fine shifts as diagnostics, not discarded evidence.
    coarse=[compare(r(1,:),r(13,:),"1e-5 replay vs fine");compare(r(9,:),r(15,:),"1e-5 replay vs fine")];
    writetable(coarse,fullfile(folder,'coarse_to_fine.csv'));
    % Verify area monotonicity and pressure-driven behavior; near zero handled independently.
    area_ok=r.mdot_in(2)<r.mdot_in(1)&&r.mdot_in(1)<r.mdot_in(3);
    ids=[4 1 5 6 7 8 9 10];pressure_ok=all(diff(r.mdot_in(ids))<=1e-6);
    checks=[checks;table("case_01","area trio","area monotonicity",area_ok,'VariableNames',checks.Properties.VariableNames);table("case_04","case_10","pressure monotonicity",pressure_ok,'VariableNames',checks.Properties.VariableNames)];
    writetable(checks,fullfile(folder,'convergence.csv'));
    f=figure('Visible','off','Color','w');hold on;grid on;
    plot(cases.pressure_ratio(ids),r.mdot_in(ids),'o-','DisplayName','Native');
    plot(cases.pressure_ratio(ids),cases.Bernoulli_mass_kg_s(ids),'--','DisplayName','Bernoulli reference');
    plot(cases.pressure_ratio(ids),cases.HEM_mass_kg_s(ids),':','DisplayName','HEM comparator');
    xlabel('Downstream/upstream pressure');ylabel('Mass flow (kg/s)');legend('Location','best');exportgraphics(f,fullfile(folder,'flow_comparison.png'));close(f);
catch e
    write_text(fullfile(folder,'runner_error.txt'),getReport(e,'extended','hyperlinks','off'));
    fprintf(2,'Runner error: %s\n',e.message);
    if bdIsLoaded(m),try,save_system(m,fullfile(folder,[m '_incomplete.slx']));catch,end,end
end
np=0;if ~isempty(r),np=sum(r.status=="PASS");end
qualified=height(r)==22&&np==22&&height(checks)==12&&all(checks.converged);
summary=struct('matlab',version,'expected',22,'attempted',height(r),'passed',np,'checks_pass',height(checks)==12&&all(checks.converged),'qualified',qualified,'note','Forward pressure-driven native Bernoulli restriction numerical qualification only; no manufacturer data, no dynamic valve actuator or TXV claim.');
write_text(fullfile(folder,'summary.json'),jsonencode(summary,'PrettyPrint',true));disp(summary);
diary off;zip([folder '.zip'],folder);fprintf('Upload evidence: %s.zip\n',folder);
end
function row=compare(y,x,stage)
ok=y.status=="PASS"&&x.status=="PASS"&&abs(y.mdot_in-x.mdot_in)<=max(1e-6,.005*abs(y.mdot_in))&&abs(y.T_out-x.T_out)<=.1&&abs(y.delta_h_Jkg-x.delta_h_Jkg)<=100;
row=table(y.case_id,x.case_id,stage,ok,'VariableNames',{'baseline','comparison','stage','converged'});
end
function apply_case(m,a,nom)
set_param([m '/Supply'],'reservoir_pressure',num(a.p_in_Pa),'reservoir_temperature',num(a.T_in_K));
sink=a.sink_K;if abs(a.pressure_ratio-1)<1e-10,sink=a.T_in_K;end
set_param([m '/Sink'],'reservoir_pressure',num(a.p_out_Pa),'reservoir_temperature',num(sink));
set_param([m '/Area'],'Value',num(nom.effective_area_Bernoulli_m2*a.area_scale/.64));
set_param([m '/R134a'],'q_rev',num(a.q_rev));
if a.tight,set_param(m,'RelTol','1e-8','AbsTol','1e-10','MaxStep','0.01');else,set_param(m,'RelTol','1e-6','AbsTol','1e-8','MaxStep','0.05');end
end
function row=assess(s,a)
row=empty_row(a);stable=true;
for n=signals()
 name=n{1};ts=s.get(name);t=ts.Time(:);v=ts.Data(:);
 assert(numel(t)==numel(v)&&all(isfinite(v))&&all(isfinite(t)),['Invalid ' name]);
 sel=t>=1.5;assert(nnz(sel)>=2&&t(end)>=1.999,['Incomplete ' name]);
 x=v(sel);row.(name)=mean(x);stable=stable&&(max(x)-min(x)<=max(1e-6,.001*max(abs(mean(x)),1e-3)));
end
row.energy_residual_W=row.phi_out-row.phi_in;row.mass_residual_kg_s=row.mdot_out-row.mdot_in;
row.delta_h_Jkg=row.h_out-row.h_in;row.T_error_K=row.T_out-a.T_out_K;row.steady=stable;
basic=[stable,abs(row.p_in-a.p_in_Pa)<=.005*a.p_in_Pa,abs(row.p_out-a.p_out_Pa)<=.005*a.p_out_Pa,abs(row.T_in-a.T_in_K)<=1,...
 abs(row.mass_residual_kg_s)<=max(1e-6,.001*abs(row.mdot_in)),abs(row.energy_residual_W)<=max(1,.001*max(abs([row.phi_in row.phi_out])))];
labels=["steady","inlet pressure","outlet pressure","inlet temperature","mass closure","energy closure"];
if abs(a.pressure_ratio-1)<1e-10
 basic=[basic,abs(row.mdot_in)<=1e-5,abs(row.mdot_out)<=1e-5];labels=[labels,"zero inlet flow","zero outlet flow"];
else
 row.flow_error_pct=100*(row.mdot_in/a.Bernoulli_mass_kg_s-1);row.flux_delta_h_Jkg=row.energy_residual_W/row.mdot_in;
 threshold=5;if abs(a.subcool_K-3)<1e-10&&abs(a.area_scale-1)<1e-10&&abs(a.pressure_ratio-.30948416003374385)<1e-8,threshold=2;end
 basic=[basic,row.mdot_in>0,row.mdot_out>0,abs(row.flow_error_pct)<=threshold,abs(row.delta_h_Jkg)<=500,abs(row.flux_delta_h_Jkg)<=500,abs(row.T_error_K)<=1];
 labels=[labels,"forward inlet","forward outlet","Bernoulli flow agreement","sensor isenthalpy","flux isenthalpy","outlet temperature"];
end
if all(basic),row.status="PASS";row.message="all fixed checks passed";else,row.status="FAIL";row.message=strjoin(labels(~basic),"; ");end
end
function n=signals(),n={'mdot_in','mdot_out','phi_in','phi_out','p_in','p_out','T_in','T_out','h_in','h_out'};end
function row=empty_row(a)
row=table(a.case_id,a.stage,a.pressure_ratio,a.area_scale,a.Bernoulli_mass_kg_s,a.HEM_mass_kg_s,"NOT_RUN","",'VariableNames',{'case_id','stage','pressure_ratio','area_scale','Bernoulli_reference','HEM_reference','status','message'});
for n=[signals(),{'energy_residual_W','mass_residual_kg_s','delta_h_Jkg','flux_delta_h_Jkg','T_error_K','flow_error_pct'}],row.(n{1})=NaN;end
row.steady=false;
end
function s=num(x),s=sprintf('%.16g',x);end
function write_text(file,s)
fid=fopen(file,'w');assert(fid>=0,['Cannot write ' file]);clean=onCleanup(@()fclose(fid)); %#ok<NASGU>
fprintf(fid,'%s',char(s));
end
