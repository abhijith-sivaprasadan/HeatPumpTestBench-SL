function run_p26b(root)
% P2.6b: transient excitation and native internal-state evidence, not qualification.
id=strrep(char(java.util.UUID.randomUUID),'-','_');
folder=fullfile(root,'results',['run_' id]);mkdir(folder);
diary(fullfile(folder,'console.txt'));cleanup=onCleanup(@()diary('off')); %#ok<NASGU>
m=['HP_ValveSchedule_' id(1:8)];src='HP_Closed_e21a8a3d';
results=table(); build_ok=false;
try
    fprintf('P2.6b %s\n%s\n',folder,version);
    assert(~bdIsLoaded(src),'Close previous HP_Closed_e21a8a3d model before running.');
    load_system(fullfile(root,'reference',[src '.slx']));
    save_system(src,fullfile(folder,[m '.slx'])); 
    if bdIsLoaded(src),close_system(src,0);end
    if ~bdIsLoaded(m),load_system(fullfile(folder,[m '.slx']));end
    assert(bdIsLoaded(m),'Copied model not loaded');
    % Substitute speed and area commands only; all physical masks and ports remain.
    b=[m '/RPM'];pos=get_param(b,'Position');delete_line(m,'RPM/1','RPM_to_PS/1');delete_block(b);
    add_block('simulink/Sources/From Workspace',b,'Position',pos,'VariableName','rpm_profile','Interpolate','on','SampleTime','0');
    add_line(m,'RPM/1','RPM_to_PS/1','autorouting','on');
    % Preserve original valve area and add a feedforward signal (no feedback).
    b=[m '/Area'];A0=str2double(get_param(b,'Value'));assert(isfinite(A0)&&A0>0);
    pos=get_param(b,'Position');delete_line(m,'Area/1','Area_to_PS/1');delete_block(b);
    add_block('simulink/Sources/From Workspace',b,'Position',pos,'VariableName','area_profile','Interpolate','on','SampleTime','0');
    add_line(m,'Area/1','Area_to_PS/1','autorouting','on');
    steady=readtable(fullfile(root,'reference','superheat_target_cases.csv'),'TextType','string');
    rpm_grid=[2700;3000;3300];scale_grid=NaN(3,1);keys=["rpm_2700";"nominal";"rpm_3300"];
    for ii=1:3
        ix=steady.rpm==rpm_grid(ii)&steady.case_id==keys(ii); 
        assert(nnz(ix)==1);scale_grid(ii)=steady.required_area_scale(ix);
    end
    scale_grid=scale_grid/scale_grid(2);
    set_param([m '/R134a'],'q_rev','1e-7','q_rev_unit','Pa');
    set_param(m,'SimscapeLogType','all','SimscapeLogName','simlog','SimscapeLogLimitData','off','SimscapeLogDecimation',1, ...
        'StopTime','120','ReturnWorkspaceOutputs','on');
    mw=get_param(m,'ModelWorkspace');
    plan=table(["nominal";"down";"up";"down_tight";"up_tight"],[3000;2850;3150;2850;3150], ...
        [1e-6;1e-6;1e-6;1e-8;1e-8],[.05;.05;.05;.01;.01], ...
        'VariableNames',{'case_id','target_rpm','RelTol','MaxStep_s'});
    writetable(plan,fullfile(folder,'plan.csv'));
    assignin(mw,'rpm_profile',[0 3000;120 3000]);assignin(mw,'area_profile',[0 A0;120 A0]);save_system(m);open_system(m);build_ok=true;
    sat=readtable(fullfile(root,'reference','saturation.csv'));
    for j=1:height(plan)
        d=plan(j,:);p=fullfile(folder,char(d.case_id));mkdir(p);
        row=empty_row(d);
        fprintf('%s: speed target %.0f rpm, MaxStep %g s\n',d.case_id,d.target_rpm,d.MaxStep_s);
        try
            % Settle at nominal, ramp 30–40s, hold to 70s, return by 80s.
            profile=[0 3000;30 3000;40 d.target_rpm;70 d.target_rpm;80 3000;120 3000];
            area_profile=[profile(:,1), A0*interp1(rpm_grid,scale_grid,profile(:,2),'linear')];
            assignin(mw,'rpm_profile',profile);assignin(mw,'area_profile',area_profile);
            set_param(m,'RelTol',num(d.RelTol),'AbsTol',num(d.RelTol/100),'MaxStep',num(d.MaxStep_s));
            s=sim(m,'ReturnWorkspaceOutputs','on'); 
            save(fullfile(p,'raw.mat'),'s','profile','area_profile','-v7.3');
            [row,T]=assess(s,row,sat,profile);
            T.area_command=interp1(area_profile(:,1),area_profile(:,2),T.t);
            writetable(T,fullfile(p,'port_traces.csv'));
            try
                row.log_leaves=export_logs(s,p);
                row.log_export_ok=row.log_leaves>0;
                lg=s.get('simlog');
                va=lg.Valve.area_in.series;ta=va.time;aa=va.values('m^2');
                ta=ta(:);aa=aa(:);assert(numel(ta)==numel(aa),'Invalid valve area trace');
                expected=interp1(area_profile(:,1),area_profile(:,2),min(max(ta,0),120),'linear');
                row.area_tracking_max_relative=max(abs(aa-expected))/A0;
                if row.area_tracking_max_relative>1e-4
                    row.status="FLAGGED";row.message=row.message+"; valve tracking";
                end
            catch le
                write_text(fullfile(p,'log_error.txt'),getReport(le,'extended','hyperlinks','off'));
            end
            try,plot_case(T,p);catch pe,write_text(fullfile(p,'plot_error.txt'),pe.message);end
        catch e
            row.status="ERROR";row.message=string(e.message);
            write_text(fullfile(p,'error.txt'),getReport(e,'extended','hyperlinks','off'));
        end
        results=[results;row]; %#ok<AGROW>
        writetable(results,fullfile(folder,'cases.csv'));disp(row);
    end
catch e
    fprintf(2,'Build/campaign error: %s\n',e.message);
    write_text(fullfile(folder,'build_error.txt'),getReport(e,'extended','hyperlinks','off'));
end
if height(results)==5
    try
    base=readtable(fullfile(root,'evidence','cases.csv'),'TextType','string');
    assert(all(base.case_id==results.case_id),'Baseline case order mismatch');
    comparison=table(results.case_id,base.status,results.status,base.SH_min_K,results.SH_min_K,base.SC_min_K,results.SC_min_K,base.pinch_e_min_K,results.pinch_e_min_K,'VariableNames',{'case_id','fixed_status','scheduled_status','fixed_SH_min_K','scheduled_SH_min_K','fixed_SC_min_K','scheduled_SC_min_K','fixed_pinch_e_min_K','scheduled_pinch_e_min_K'});
    writetable(comparison,fullfile(folder,'fixed_vs_scheduled.csv'));
    cols={'p1_min_Pa','p1_max_Pa','p2_min_Pa','p2_max_Pa','Qc_min_W','Qc_max_W','shaft_max_W','max_cond_mass_change_kg','max_energy_change_J'};
    D=NaN(2,numel(cols));
    for k=1:2
        a=results{k+1,cols};b=results{k+3,cols};
        D(k,:)=abs(a-b);
    end
    convergence=array2table(D,'VariableNames',cols);
    convergence.case_id=["down";"up"];
    writetable(convergence,fullfile(folder,'refinement_absolute_difference.csv'));
    catch ce,write_text(fullfile(folder,'comparison_error.txt'),getReport(ce,'extended','hyperlinks','off'));end
end
completed=0;exports=0;
if ~isempty(results),completed=nnz(results.status~="ERROR"&results.status~="NOT_RUN");exports=nnz(results.log_export_ok);end
summary=struct('build_ok',build_ok,'attempted',height(results),'completed',completed,'internal_log_exports',exports, ...
    'charge_qualification',false,'transient_energy_qualification',false,'scope','Feedforward valve scheduling experiment; no feedback or full transient qualification');
write_text(fullfile(folder,'summary.json'),jsonencode(summary,'PrettyPrint',true));disp(summary);
diary off;zip([folder '.zip'],folder);fprintf('Upload evidence: %s.zip\n',folder);
end
function r=empty_row(d)
r=[d,table("NOT_RUN","",false,0,'VariableNames',{'status','message','log_export_ok','log_leaves'})];
for n={'p1_min_Pa','p1_max_Pa','p2_min_Pa','p2_max_Pa','Qc_min_W','Qc_max_W','shaft_max_W','SH_min_K','SC_min_K','pinch_c_min_K','pinch_e_min_K','min_m_kg_s','rpm_error_max','max_cond_mass_change_kg','max_evap_mass_change_kg','max_net_mass_change_kg','max_energy_change_J','final_energy_change_J','final_Qc_W','max_comp_mass_error_kg_s','max_valve_mass_error_kg_s','port_quadrature_mass_diff_kg','port_quadrature_energy_diff_J','area_tracking_max_relative'}
    r.(n{1})=NaN;
end
end
function [r,T]=assess(s,r,sat,profile)
names={};for i=1:4,for k={'m','phi','p','T','h'},names{end+1}=sprintf('%s%d',k{1},i);end,end %#ok<AGROW>
names=[names,{'torque','omega','Cmi','Cfi','Cmo','Cfo','CTi','CTo','Emi','Efi','Emo','Efo','ETi','ETo'}];
% Common union of native sample times preserves solver/command changes.
t=[]; data=cell(numel(names),2);
for j=1:numel(names)
    ts=s.get(names{j});tt=ts.Time(:);v=ts.Data(:);
    assert(numel(tt)==numel(v)&&all(isfinite(tt))&&all(isfinite(v))&&tt(1)<=1e-7&&tt(end)>=120-1e-7,['Incomplete ' names{j}]);
    [tt,ix]=unique(tt,'last');v=v(ix);data(j,:)={tt,v};t=[t;tt]; %#ok<AGROW>
end
t=unique([0;120;t(t>=0&t<=120);profile(:,1)]);T=table(t);
for j=1:numel(names)
    tt=data{j,1};v=data{j,2};T.(names{j})=interp1(tt,v,min(max(t,tt(1)),tt(end)),'linear');
end
T.rpm_command=interp1(profile(:,1),profile(:,2),t);T.rpm_measured=T.omega*60/(2*pi);
T.Qc=T.Cfo-T.Cfi;T.Qe=T.Efi-T.Efo;T.shaft=T.torque.*T.omega;
T.SH=T.T1-interp1(sat.p_Pa,sat.T_sat_K,T.p1);T.SC=interp1(sat.p_Pa,sat.T_sat_K,T.p3)-T.T3;
T.pinch_c=min(T.T2-T.CTo,T.T3-T.CTi);T.pinch_e=min(T.ETi-T.T1,T.ETo-T.T4);
T.cond_mass_rate=T.m2-T.m3;T.evap_mass_rate=T.m4-T.m1;
T.cond_mass_delta=cumtrapz(t,T.cond_mass_rate);T.evap_mass_delta=cumtrapz(t,T.evap_mass_rate);
T.net_mass_delta=T.cond_mass_delta+T.evap_mass_delta;
T.cond_energy_rate=T.phi2-T.phi3-T.Qc;T.evap_energy_rate=T.phi4-T.phi1+T.Qe;
T.comp_energy_residual=T.phi2-T.phi1-T.shaft;T.valve_energy_residual=T.phi3-T.phi4;
T.energy_rate=T.Qe+T.shaft-T.Qc;
T.energy_delta=cumtrapz(t,T.energy_rate);
T.cond_energy_delta=cumtrapz(t,T.cond_energy_rate);T.evap_energy_delta=cumtrapz(t,T.evap_energy_rate);
r.p1_min_Pa=min(T.p1);r.p1_max_Pa=max(T.p1);r.p2_min_Pa=min(T.p2);r.p2_max_Pa=max(T.p2);
r.Qc_min_W=min(T.Qc);r.Qc_max_W=max(T.Qc);r.shaft_max_W=max(T.shaft);
r.SH_min_K=min(T.SH);r.SC_min_K=min(T.SC);r.pinch_c_min_K=min(T.pinch_c);r.pinch_e_min_K=min(T.pinch_e);
r.min_m_kg_s=min([T.m1;T.m2;T.m3;T.m4]);r.rpm_error_max=max(abs(T.rpm_measured-T.rpm_command));
r.max_cond_mass_change_kg=max(abs(T.cond_mass_delta));r.max_evap_mass_change_kg=max(abs(T.evap_mass_delta));r.max_net_mass_change_kg=max(abs(T.net_mass_delta));
r.max_energy_change_J=max(abs(T.energy_delta));r.final_energy_change_J=T.energy_delta(end);r.final_Qc_W=T.Qc(end);
r.max_comp_mass_error_kg_s=max(abs(T.m1-T.m2));r.max_valve_mass_error_kg_s=max(abs(T.m3-T.m4));
% A decimated quadrature comparison detects unresolved integrals, not a proof of convergence.
idx=unique([1:2:height(T),height(T)]);
r.port_quadrature_mass_diff_kg=max(abs([trapz(t(idx),T.cond_mass_rate(idx))-T.cond_mass_delta(end),trapz(t(idx),T.evap_mass_rate(idx))-T.evap_mass_delta(end)]));
r.port_quadrature_energy_diff_J=abs(trapz(t(idx),T.energy_rate(idx))-T.energy_delta(end));
flags=[all(isfinite(T.SH))&&all(isfinite(T.SC)),r.SH_min_K>0,r.SC_min_K>0,r.pinch_c_min_K>0,r.pinch_e_min_K>0,r.min_m_kg_s>0,all(T.p2>T.p1),r.rpm_error_max<=1];
labels=["property table range","superheat","subcooling","condenser terminal approach","evaporator terminal approach","forward flow","pressure lift","speed tracking"];
if all(flags),r.status="OBSERVED";r.message="transient completed; no qualification";
else,r.status="FLAGGED";r.message=strjoin(labels(~flags),"; ");end
end
function count=export_logs(s,p)
log=s.get('simlog');
assert(isa(log,'simscape.logging.Node'),'simlog missing or unexpected type');
try,tree=evalc('print(log)');write_text(fullfile(p,'log_tree.txt'),tree);catch e,write_text(fullfile(p,'log_tree_error.txt'),e.message);end
rows=cell(0,8);tgrid=(0:.05:120)';wide=table(tgrid);
for b={'Condenser','Evaporator','Compressor','Valve'}
    try
        node=log.(b{1});
        [rows,wide]=walk(node,b{1},rows,wide,tgrid);
    catch e
        rows(end+1,:)={b{1},'',0,0,NaN,NaN,'',e.message}; %#ok<AGROW>
    end
end
M=cell2table(rows,'VariableNames',{'path','unit','points','columns','start_s','end_s','csv_columns','message'});
writetable(M,fullfile(p,'log_inventory.csv'));writetable(wide,fullfile(p,'internal_traces.csv'));
count=width(wide)-1;
end
function [rows,wide]=walk(node,path,rows,wide,tgrid)
try
    ids=childIds(node);
catch
    try,ids=node.childIds;catch e,error('Cannot enumerate children for %s: %s',path,e.message);end
end
ids=cellstr(string(ids));
if ~isempty(ids)
    for k=1:numel(ids)
        try
            [rows,wide]=walk(node.(ids{k}),[path '.' ids{k}],rows,wide,tgrid);
        catch e
            rows(end+1,:)={[path '.' ids{k}],'',0,0,NaN,NaN,'',e.message}; %#ok<AGROW>
        end
    end
    return
end
try
    z=node.series;tt=z.time;tt=tt(:);v=z.values;unit=char(string(z.unit));
    if isempty(tt),return,end
    if size(v,1)~=numel(tt)&&ismatrix(v)&&size(v,2)==numel(tt),v=v.';end
    assert(size(v,1)==numel(tt)&&ismatrix(v),'Unsupported series dimensions');
    [tt,ix]=unique(tt,'last');v=v(ix,:);cols=strings(1,size(v,2));
    assert(tt(1)<=1e-7&&tt(end)>=120-1e-7&&numel(tt)>1,'Truncated series');
    for j=1:size(v,2)
        col=sprintf('v%04d',width(wide));cols(j)=string(col);
        wide.(col)=interp1(tt,v(:,j),min(max(tgrid,tt(1)),tt(end)),'linear');
    end
    rows(end+1,:)={path,unit,numel(tt),size(v,2),tt(1),tt(end),char(strjoin(cols,',')),'OK'};
catch e
    rows(end+1,:)={path,'',0,0,NaN,NaN,'',e.message};
end
end
function plot_case(T,p)
f=figure('Visible','off');c=onCleanup(@()close(f)); %#ok<NASGU>
tiledlayout(2,2);
nexttile;plot(T.t,[T.rpm_command T.rpm_measured]);ylabel('rpm');legend('command','measured');
nexttile;plot(T.t,[T.Qc T.Qe T.shaft]/1000);ylabel('kW');legend('Qc','Qe','shaft');
nexttile;plot(T.t,1000*[T.cond_mass_delta T.evap_mass_delta T.net_mass_delta]);ylabel('Port-integrated mass change (g)');legend('cond.','evap.','net');
nexttile;plot(T.t,T.energy_delta);ylabel('Port-integrated energy (J)');xlabel('Time (s)');
exportgraphics(f,fullfile(p,'transient.png'),'Resolution',150);
end
function s=num(x),s=sprintf('%.16g',x);end
function write_text(file,s)
fid=fopen(file,'w');assert(fid>=0);clean=onCleanup(@()fclose(fid)); %#ok<NASGU>
fprintf(fid,'%s',char(s));
end
