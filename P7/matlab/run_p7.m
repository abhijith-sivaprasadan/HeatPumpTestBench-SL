function run_p7(root,pilot)
% P7 water-side initialization / temporary valve-gain diagnostic; no plant rewiring.
if nargin<2,pilot=false;end
id=strrep(char(java.util.UUID.randomUUID),'-','_');
folder=fullfile(root,'results',['run_' id]);mkdir(folder);
diary(fullfile(folder,'console.txt'));cleanup=onCleanup(@()diary('off')); %#ok<NASGU>
m=['HP_P7Diagnostics_' id(1:8)];src='HP_Appliance_92a7acfc';
plan=readtable(fullfile(root,'plan.csv'),'TextType','string');
assert(height(plan)==26 && numel(unique(plan.case_id))==26);
if pilot,plan=plan(ismember(plan.case_id,["nominal_i0_g100","nominal_i1_g100","cold_i0_g100","cold_i1_g96"]),:);end
writetable(plan,fullfile(folder,'plan.csv'));R=table();build_ok=false;
try
 fprintf('P7 %s\n%s\n',folder,version);
 ref=fullfile(root,'reference');source=fullfile(ref,[src '.slx']);
 if ~isfile(source)
  repo=fileparts(root);source=fullfile(repo,'evidence','host','P3.3','attempt_02',[src '.slx']);ref=fullfile(repo,'P3','3.3','reference');
 end
 assert(~bdIsLoaded(src),'Close existing source model before running');
 assert(strcmp(sha256(source),'dcec1976eb7f487ef9fa2ad1fc7e207429d70ac4d3165439d328fa46cccd1aa8'),'Source SLX SHA mismatch');
 copyfile(fullfile(ref,'saturation.csv'),fullfile(folder,'saturation.csv'));
 copyfile(fullfile(ref,'superheat_target_cases.csv'),fullfile(folder,'superheat_target_cases.csv'));
 copyfile(fullfile(ref,'nominal_area.txt'),fullfile(folder,'nominal_area.txt'));
 load_system(source);save_system(src,fullfile(folder,[m '.slx']));if bdIsLoaded(src),close_system(src,0);end
 if ~bdIsLoaded(m),load_system(fullfile(folder,[m '.slx']));end
 sat=readtable(fullfile(ref,'saturation.csv'));steady=readtable(fullfile(ref,'superheat_target_cases.csv'),'TextType','string');n=steady(steady.case_id=="nominal",:);assert(height(n)==1);
 A0=str2double(strtrim(fileread(fullfile(ref,'nominal_area.txt'))));mw=get_param(m,'ModelWorkspace');
 set_param([m '/FaultSelection'],'Value','0');set_param([m '/DemandDrop'],'Value','0');set_param([m '/ActuationSelection'],'Value','1');
 set_param([m '/RampRate'],'Value','15');set_param([m '/SpeedFloor'],'Value','2700');set_param([m '/CoordEnable'],'Value','1');
 set_param([m '/ApplianceKind'],'Value','0');set_param([m '/ApplianceFeedback'],'Value','0');
 assert(strcmp(get_param([m '/ApplianceReference'],'OutputAfterFinalValue'),'Holding final value'));
 set_param(m,'SimscapeLogType','all','SimscapeLogName','simlog','SimscapeLogLimitData','off','SimscapeLogDecimation',1,'ReturnWorkspaceOutputs','on','FastRestart','off');
 set_param([m '/ValveGain'],'Interpolate','on','OutputAfterFinalValue','Holding final value');
 copyfile(fullfile(root,'p6_reference.csv'),fullfile(folder,'p6_reference.csv'));
 build_ok=true;
 digital={'sv_applied','sv_mode','sv_permit','sv_fault','sv_pump','app_ref','app_request','app_i','area_command'};
 continuous={'omega','torque','p1','p2','p3','T1','T2','T3','T4','CTi','CTo','ETi','ETo','Cmi','Emi','m1','m2','m3','m4','Cfi','Cfo','Efi','Efo','area_applied'};
 names=[digital continuous];
 for j=1:height(plan)
  d=plan(j,:);p=fullfile(folder,char(d.case_id));mkdir(p);
  M=empty_metrics();message="";last_warning="";warning_id="";warnings=NaN;elapsed_s=NaN;clock=tic;
  fprintf('CASE_BEGIN %02d/%02d %s\n',j,height(plan),d.case_id);
  try
   set_param([m '/CWFlowSource'],'mass_flow',num(n.mw_c*d.cond_flow_factor));set_param([m '/EWFlowSource'],'mass_flow',num(n.mw_e*d.evap_flow_factor));
   set_param([m '/CWInlet'],'reservoir_temperature',num(n.tw_c+d.sink_delta_K));set_param([m '/EWInlet'],'reservoir_temperature',num(n.tw_e+d.source_delta_K));
   % Only explicit initial TL targets differ. Nominal ratings/2P targets stay untouched.
   [tc,te]=water_targets(d);
   for b=["Condenser","Evaporator"]
    blk=[m '/' char(b)];assert(strcmp(get_param(blk,'nominal_init_2P'),'true'));
    if d.water_init==0
     set_param(blk,'nominal_init_TL','true','p_init_TL','0.101325','T_init_TL','293.15');
    else
     val=tc;if b=="Evaporator",val=te;end
     set_param(blk,'nominal_init_TL','false','p_init_TL','0.19995','p_init_TL_unit','MPa','T_init_TL',num(val),'T_init_TL_unit','K');
    end
   end
   cfg=table(["Condenser";"Evaporator"], [string(get_param([m '/Condenser'],'nominal_init_TL'));string(get_param([m '/Evaporator'],'nominal_init_TL'))], ...
     [str2double(get_param([m '/Condenser'],'T_init_TL'));str2double(get_param([m '/Evaporator'],'T_init_TL'))], ...
     [str2double(get_param([m '/Condenser'],'p_init_TL'));str2double(get_param([m '/Evaporator'],'p_init_TL'))], ...
     'VariableNames',{'block','nominal_init_TL','T_init_K','p_init_MPa'});
   writetable(cfg,fullfile(p,'initialization_settings.csv'));
   stop=d.stop_s;qref=7994.288843+2.08254*(d.rpm-3000);
   assignin(mw,'rpm_profile',[0 3000;stop 3000]);assignin(mw,'area_profile',[0 A0;stop A0]);assignin(mw,'gain_profile',[0 d.gain_initial;10 d.gain_initial;60 1;stop 1]);assignin(mw,'appliance_ref',[0 qref;stop qref]);
   set_param(m,'StopTime',num(stop),'RelTol',num(d.RelTol),'AbsTol',num(d.RelTol/100),'MaxStep',num(d.MaxStep_s));
   if j==1,save_system(m);end
   lastwarn('');s=sim(m,'ReturnWorkspaceOutputs','on');[w,wi]=lastwarn;last_warning=string(w);warning_id=string(wi);
   warnings=numel(s.SimulationMetadata.ExecutionInfo.WarningDiagnostics);
   % Preserve every native logged timestamp and nominal 0.05 s analysis points.
   t=(0:.05:stop)';for k=1:numel(names),ts=s.get(names{k});t=[t;ts.Time(:)];end
   % Log internal modeled two-phase mass in each HX; not total physical charge.
   lg=s.get('simlog');
   [ct,cm]=mass_series(lg.Condenser.two_phase_fluid_1.mass,stop);
   [et,em]=mass_series(lg.Evaporator.two_phase_fluid_1.mass,stop);
   t=[t;ct;et;10;60];t=unique(t(t>=0&t<=stop));T=table(t);
   for k=1:numel(names)
    method='linear';if any(strcmp(names{k},digital)),method='previous';end
    T.(names{k})=sample(s,names{k},t,method);
   end
   T.cond_mass_kg=interp1(ct,cm,min(max(t,ct(1)),ct(end)));
   T.evap_mass_kg=interp1(et,em,min(max(t,et(1)),et(end)));
   T.gain_expected=interp1([0;10;60;stop],[d.gain_initial;d.gain_initial;1;1],t);
   T.rpm=T.omega*60/(2*pi);T.Qc=T.Cfo-T.Cfi;T.Qe=T.Efi-T.Efo;T.shaft=T.omega.*T.torque;
   T.SH=T.T1-interp1(sat.p_Pa,sat.T_sat_K,T.p1);T.SC=interp1(sat.p_Pa,sat.T_sat_K,T.p3)-T.T3;
   T.pinchC=min(T.T2-T.CTo,T.T3-T.CTi);T.pinchE=min(T.ETi-T.T1,T.ETo-T.T4);
   % Write trace before evaluating screens so out-of-table states remain inspectable.
   write_trace(T,fullfile(p,'trace.csv'));
   assert(all(isfinite(T{:,2:end}),'all'),'Nonfinite data or outside saturation table');
   M=p6_metrics(T,d,warnings,last_warning);
   M.p6_status=M.status;
   % Test synchronized integer-second samples; merged-time interpolation can smear controller steps.
   ix=ismember(T.t,(0:stop)');assert(nnz(ix)==stop+1);
   M.gain_error=max(abs(T.area_applied(ix)./T.area_command(ix)-T.gain_expected(ix)));
   M.gain_ok=M.gain_error<=1e-5;
   mass=T.cond_mass_kg+T.evap_mass_kg;
   M.initial_inventory_kg=mass(1);M.inventory_span_kg=max(mass)-min(mass);
   M.inventory_consistent=M.inventory_span_kg<=1e-6 && all(T.cond_mass_kg>0 & T.evap_mass_kg>0);
   M.initial_CTo_K=T.CTo(1);M.initial_ETo_K=T.ETo(1);
   M.water_target_ok=d.water_init==0 || (abs(T.CTo(1)-tc)<=.2 && abs(T.ETo(1)-te)<=.2);
   if ~M.gain_ok || ~M.inventory_consistent || ~M.water_target_ok,M.status="FLAGGED";end
   % Raw time-series for the first / sentinel and flagged cases.
   if j==1 || d.group=="tight"
    save(fullfile(p,'raw.mat'),'s','-v7.3');
   end
  catch e
   message=string(e.message);write_text(fullfile(p,'error.txt'),getReport(e,'extended','hyperlinks','off'));M.status="ERROR";
  end
  elapsed_s=toc(clock);row=[d struct2table(M,'AsArray',true) table(warnings,last_warning,warning_id,elapsed_s,message)];
  R=[R;row];writetable(R,fullfile(folder,'cases.csv'));fprintf('CASE_END %s %s %.1f s\n',d.case_id,M.status,elapsed_s);
  % A failed first simulation is likely a shared configuration error. Stop early.
  if j==1 && M.status=="ERROR",error('Nominal anchor execution failed: %s',char(message));end
 end
catch e
 fprintf(2,'Build/campaign error: %s\n',e.message);write_text(fullfile(folder,'build_error.txt'),getReport(e,'extended','hyperlinks','off'));
end
if ~isempty(R)
 try,p7_plots(R,folder);catch e,write_text(fullfile(folder,'plot_error.txt'),getReport(e,'extended','hyperlinks','off'));end
end
ncase=height(R);pass=0;flag=0;errors=0;if ncase>0,pass=nnz(R.status=="PASS");flag=nnz(R.status=="FLAGGED");errors=nnz(R.status=="ERROR");end
S=struct('build_ok',build_ok,'pilot_only',pilot,'expected',height(plan),'attempted',ncase,'pass',pass,'flagged',flag,'errors',errors,'complete_campaign',~pilot && ncase==26 && errors==0,'qualification_pending_independent_audit',true,'scope','Fixed-boundary hot-running water initialization and temporary valve area gain diagnostic; no hardware, charge, safety, steady-storage validation');
write_text(fullfile(folder,'summary.json'),jsonencode(S,'PrettyPrint',true));disp(S);
diary off;if bdIsLoaded(m),close_system(m,0);end
zip([folder '.zip'],folder);fprintf('Upload evidence: %s.zip\n',folder);
end
function M=empty_metrics()
names={'mean_Qc_W','mean_Qe_W','mean_shaft_W','shaft_COP','mean_SH_K','mean_SC_K','mean_pressure_ratio','mean_Tout_K','mean_discharge_K','mean_area_m2','mean_rpm','min_SH_K','min_SC_K','min_pinchC_K','min_pinchE_K','min_flow_kg_s','hold_min_SH_K','max_p_high_Pa','max_Tout_K','hold_energy_residual_W','hold_energy_rel','hold_Q_drift_rel','hold_SH_drift_K','final_rpm_error','mean_Cmi','mean_Emi','mean_CTi','mean_ETi'};
M=cell2struct(num2cell(nan(size(names))),names,2);M.boundary_ok=false;M.full_physical=false;M.endpoint_physical=false;M.digital=false;M.settled=false;M.status="ERROR";
M.p6_status="ERROR";M.gain_error=NaN;M.gain_ok=false;M.initial_inventory_kg=NaN;M.inventory_span_kg=NaN;M.inventory_consistent=false;M.initial_CTo_K=NaN;M.initial_ETo_K=NaN;M.water_target_ok=false;
end
function v=sample(s,n,t,method)
ts=s.get(n);tt=ts.Time(:);x=ts.Data(:);assert(numel(tt)==numel(x)&&all(isfinite(x))&&tt(1)<=1e-7&&tt(end)>=t(end)-1e-7,['Incomplete ' n]);[tt,ix]=unique(tt,'last');v=interp1(tt,x(ix),min(max(t,tt(1)),tt(end)),method);
end
function h=sha256(p)
f=fopen(p,'rb');assert(f>=0);c=onCleanup(@()fclose(f));b=fread(f,Inf,'*uint8');md=java.security.MessageDigest.getInstance('SHA-256');md.update(typecast(b(:),'int8'));h=lower(reshape(dec2hex(typecast(md.digest(),'uint8'),2).',1,[]));
end
function s=num(x),s=sprintf('%.16g',x);end
function write_text(file,s),fid=fopen(file,'w');assert(fid>=0);c=onCleanup(@()fclose(fid));fprintf(fid,'%s',char(s));end %#ok<NASGU>

function write_trace(T,p)
% 17 significant digits preserve distinct near-coincident solver timestamps.
fid=fopen(p,'w');assert(fid>=0);c=onCleanup(@()fclose(fid)); %#ok<NASGU>
fprintf(fid,'%s\n',strjoin(T.Properties.VariableNames,','));
fmt=[repmat('%.17g,',1,width(T)-1) '%.17g\n'];fprintf(fid,fmt,T{:,:}.');
end

function [tc,te]=water_targets(d)
% Prior executed P2.6b nominal water outlet temperatures; preserve nominal
% temperature rise/drop divided by flow multiplier as a first-order hypothesis.
tc=303.15+d.sink_delta_K+(308.150289682078-303.15)/d.cond_flow_factor;
te=285.15+d.source_delta_K+(280.172200939969-285.15)/d.evap_flow_factor;
end
function [t,m]=mass_series(node,stop)
z=node.series;assert(strcmp(char(string(z.unit)),'kg'),'Unexpected inventory unit');
t=z.time;t=t(:);m=z.values;m=m(:);assert(numel(t)==numel(m)&&all(isfinite(m))&&t(1)<=1e-7&&t(end)>=stop-1e-7);
[t,ix]=unique(t,'last');m=m(ix);
end
