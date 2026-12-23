function run_p22c(root)
ref=fullfile(root,'reference');
a=readtable(fullfile(ref,'native_target_cases.csv'),'TextType','string');
baseline=readtable(fullfile(ref,'qualification.csv'),'TextType','string');
id=strrep(char(java.util.UUID.randomUUID),'-','_');
folder=fullfile(root,'results',['run_' id]);mkdir(folder);
diary(fullfile(folder,'console.txt')); dc=onCleanup(@()diary('off')); %#ok<NASGU>
model=['HP_CompressorDiag_' id(1:8)];
src=fullfile(ref,'HP_Compressor_43a7c14c.slx');
dest=fullfile(folder,[model '.slx']);copyfile(src,dest);
results=table(); checks=table();
try
    h=load_system(dest); m=get_param(h,'Name');
    mc=onCleanup(@()close_system(m,0)); %#ok<NASGU>
    assert(strcmp(get_param([m '/R134a'],'q_rev_unit'),'Pa'),'q_rev unit mismatch');
    assert(abs(str2double(get_param([m '/R134a'],'q_rev'))-0.01)<1e-12,'baseline q_rev mismatch');
    % Fixed, predeclared refinement sequence; no changes to compressor, geometry or cases.
    q=[1e-2,1e-3,1e-4,1e-5];
    plan=table();
    for j=1:4
        for k=1:height(a)
            plan=[plan;task(k,q(j),360,1e-6,1e-8,0.05,"refinement")]; %#ok<AGROW>
        end
    end
    for k=1:height(a)
        plan=[plan;task(k,q(end),360,1e-8,1e-10,0.01,"solver_tight")]; %#ok<AGROW>
    end
    % Reverse-flow boundary sensitivity; the three failing cases selected a priori.
    for j=[1,4]
        for k=[1,4,8]
            for sink=[340,380]
                plan=[plan;task(k,q(j),sink,1e-6,1e-8,0.05,"sink_probe")]; %#ok<AGROW>
            end
        end
    end
    writetable(plan,fullfile(folder,'plan.csv'));
    for j=1:height(plan)
        t=plan(j,:); b=a(t.case_index,:);
        fprintf('%02d/%02d %s %s q_rev %.0e Pa sink %.0f K\n',j,height(plan),char(b.case_id),char(t.stage),t.q_rev,t.sink_K);
        try
            apply_case(m,b);
            set_param([m '/Discharge'],'reservoir_temperature',num(t.sink_K));
            set_param([m '/R134a'],'q_rev',num(t.q_rev));
            set_param(m,'RelTol',num(t.rel_tol),'AbsTol',num(t.abs_tol),'MaxStep',num(t.max_step));
            s=sim(m,'ReturnWorkspaceOutputs','on');
            % Export raw data before assessment.
            save(fullfile(folder,sprintf('case_%02d_raw.mat',j)),'s','-v7.3');
            row=assess(s,b);
        catch e
            row=empty_row(b); row.status="ERROR";row.message=string(e.message);
            write_text(fullfile(folder,sprintf('case_%02d_error.txt',j)),getReport(e,'extended','hyperlinks','off'));
        end
        results=[results;[t,row]]; %#ok<AGROW>
        writetable(results,fullfile(folder,'sensitivity.csv'));
        fprintf('  %s T_in %.4f K T_out %.4f K\n',char(row.status),row.T_in,row.T_out);
    end
    checks=compare_checks(results,baseline,a);
    writetable(checks,fullfile(folder,'convergence.csv'));
    try,plot_results(results,a,folder);catch e,write_text(fullfile(folder,'plot_error.txt'),getReport(e));end
catch e
    write_text(fullfile(folder,'experiment_error.txt'),getReport(e,'extended','hyperlinks','off'));
    fprintf(2,'%s\n',e.message);
end
qualified=height(checks)==9 && all(checks.all_pass);
summary=struct('matlab',version,'expected_runs',57,'attempted',height(results),...
    'all_nine_converged',qualified,'note','Numerical sensitivity only; no experimental validation. Final review required.');
write_text(fullfile(folder,'summary.json'),jsonencode(summary,'PrettyPrint',true));
diary off;
zip([folder '.zip'],folder);
fprintf('Upload evidence: %s.zip\n',folder);
end

function t=task(k,q,T,rt,at,dt,stage)
t=table(k,q,T,rt,at,dt,stage,'VariableNames',{'case_index','q_rev','sink_K','rel_tol','abs_tol','max_step','stage'});
end

function checks=compare_checks(r,base,a)
checks=table();
for k=1:height(a)
    krows=r(r.case_index==k,:);
    b=krows(krows.stage=="refinement"&krows.q_rev==1e-2,:);
    c=krows(krows.stage=="refinement"&krows.q_rev==1e-4,:);
    d=krows(krows.stage=="refinement"&krows.q_rev==1e-5,:);
    e=krows(krows.stage=="solver_tight",:);
    prev=base(base.case_id==a.case_id(k),:);
    % Reproducibility does not require the old case to have passed.
    replication=close_enough(b,prev,0.01,0.0001)&&b.status==prev.status;
    refinement=close_enough(c,d,0.1,0.001);
    solver=close_enough(d,e,0.1,0.001);
    finest_pass=d.status=="PASS"&&e.status=="PASS";
    sink_checked=ismember(k,[1,4,8]);sink_pass=true;
    if sink_checked
        p=krows(krows.stage=="sink_probe"&krows.q_rev==1e-5,:);
        sink_pass=height(p)==2;
        for j=1:height(p)
            sink_pass=sink_pass&&p.status(j)=="PASS"&&close_enough(d,p(j,:),0.1,0.001);
        end
    end
    all_pass=replication&&refinement&&solver&&finest_pass&&sink_pass;
    row=table(a.case_id(k),replication,refinement,solver,finest_pass,sink_checked,sink_pass,all_pass,...
        'VariableNames',{'case_id','baseline_reproduced','q_refinement','solver_refinement','finest_original_limits','sink_checked','sink_independent','all_pass'});
    checks=[checks;row]; %#ok<AGROW>
end
end

function yes=close_enough(x,y,tolT,tolRel)
yes=false;
if height(x)~=1||height(y)~=1||x.status=="ERROR"||y.status=="ERROR",return,end
d=[abs(x.T_in-y.T_in),abs(x.T_out-y.T_out)];
rel=[abs(x.mdot_in-y.mdot_in)/abs(y.mdot_in),abs(x.shaft_W-y.shaft_W)/abs(y.shaft_W)];
yes=all(isfinite([d rel]))&&all(d<=tolT)&&all(rel<=tolRel);
end

function plot_results(r,a,folder)
f=figure('Visible','off','Color','w','Position',[100 100 1050 740]);tiledlayout(2,2);
for k=1:2
    nexttile;hold on;grid on;
    for j=1:height(a)
        x=r(r.case_index==j&r.stage=="refinement",:);
        if k==1,y=x.T_in-a.T_in_K(j);else,y=x.T_out-a.T_out_K(j);end
        plot(x.q_rev,y,'o-','DisplayName',char(a.case_id(j)));
    end
    set(gca,'XScale','log','XDir','reverse'); yline(1,'k--');yline(-1,'k--');
    xlabel('q rev (Pa)');ylabel('Temperature error (K)');legend('Location','best');
end
for k=1:2
    nexttile;hold on;grid on;
    for j=1:height(a)
        x=r(r.case_index==j&r.stage=="refinement",:);
        if k==1,y=x.mdot_error_pct;else,y=x.shaft_error_pct;end
        plot(x.q_rev,y,'o-');
    end
    set(gca,'XScale','log','XDir','reverse');xlabel('q rev (Pa)');ylabel('Error (%)');
    if k==1,title('Mass flow');else,title('Shaft power');end
end
exportgraphics(f,fullfile(folder,'refinement.png'),'Resolution',180);close(f);
end

function apply_case(m,a)
set_param([m '/Suction'],'reservoir_pressure',num(a.p_in_Pa),'reservoir_temperature',num(a.T_in_K));
% Sink energy sets reverse-flow boundary only. It is intentionally not set
% to the reference discharge temperature. At forward flow measure upstream.
set_param([m '/Discharge'],'reservoir_pressure',num(a.p_out_Pa),'reservoir_temperature','360');
set_param([m '/RPM'],'Value',num(a.speed_rpm));
end

function row=assess(s,a)
row=empty_row(a);
vars={'mdot_in','mdot_out','phi_in','phi_out','p_in','p_out','T_in','T_out','torque','omega'};
stable=true;
for k=1:numel(vars)
    name=vars{k};ts=s.get(name);t=ts.Time(:);v=ts.Data(:);
    assert(numel(t)==numel(v)&&all(isfinite(v))&&all(isfinite(t)),['Invalid data: ' name]);
    sel=t>=1.5;
    assert(nnz(sel)>=2&&t(end)>=1.999,['Incomplete final window: ' name]);
    x=v(sel); row.(name)=mean(x);
    stable=stable && (max(x)-min(x)<=max(1e-6,0.001*max(abs(mean(x)),1e-3)));
end
row.shaft_W=row.torque*row.omega;
row.electric_W=row.shaft_W/0.9;
row.energy_residual_W=row.phi_out-row.phi_in-row.shaft_W;
row.mass_residual_kg_s=row.mdot_out-row.mdot_in;
row.mdot_error_pct=100*(row.mdot_in/a.mdot_kg_s-1);
row.shaft_error_pct=100*(row.shaft_W/a.shaft_W-1);
row.torque_error_pct=100*(row.torque/a.torque_Nm-1);
row.T_error_K=row.T_out-a.T_out_K;
row.delta_h_Jkg=(row.phi_out-row.phi_in)/row.mdot_in;
row.steady=stable;
checks=[stable, row.mdot_in>0,row.mdot_out>0,row.shaft_W>0,...
    abs(row.mdot_error_pct)<=2,abs(row.shaft_error_pct)<=2,abs(row.torque_error_pct)<=2,...
    abs(row.T_error_K)<=1,abs(row.p_in/a.p_in_Pa-1)<=0.005,abs(row.p_out/a.p_out_Pa-1)<=0.005,...
    abs(row.energy_residual_W)<=max(1,0.005*row.shaft_W),...
    abs(row.mass_residual_kg_s)<=max(1e-6,0.001*row.mdot_in),...
    abs(row.omega/(a.speed_rpm*pi/30)-1)<=0.001,abs(row.T_in-a.T_in_K)<=1];
labels=["steady","forward inlet","forward outlet","positive shaft","mass flow","shaft power","torque","discharge temperature","suction pressure","discharge pressure","energy closure","mass closure","speed","suction temperature"];
if all(checks),row.status="PASS";row.message="all fixed checks passed";
else,row.status="FAIL";row.message=strjoin(labels(~checks),"; ");end
end

function row=empty_row(a)
row=table(a.case_id,"NOT_RUN","",'VariableNames',{'case_id','status','message'});
for n={'mdot_in','mdot_out','phi_in','phi_out','p_in','p_out','T_in','T_out','torque','omega',...
        'shaft_W','electric_W','energy_residual_W','mass_residual_kg_s',...
        'mdot_error_pct','shaft_error_pct','torque_error_pct','T_error_K','delta_h_Jkg'}
    row.(n{1})=NaN;
end
row.steady=false;
end


function s=num(x),s=sprintf('%.16g',x);end
function write_text(file,s)
fid=fopen(file,'w');assert(fid>=0,['Cannot write ' file]);clean=onCleanup(@()fclose(fid)); %#ok<NASGU>
fprintf(fid,'%s',char(s));
end
