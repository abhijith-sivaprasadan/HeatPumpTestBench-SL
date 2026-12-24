function run_p8_tl_candidate(root,pilot,refinement)
% Fixed nominal: same density table, derivative parameterization candidate.
assert(nargin==3 && pilot && refinement,'Candidate restricted to frozen 3-run nominal study');
if nargin<2,pilot=false;end
if nargin<3,refinement=false;end
id=strrep(char(java.util.UUID.randomUUID),'-','_');
folder=fullfile(root,'results',['run_' id]);mkdir(folder);
diary(fullfile(folder,'console.txt'));cleanup=onCleanup(@()diary('off')); %#ok<NASGU>
m=['HP_P8TLcandidate_' id(1:8)];src='HP_Appliance_92a7acfc';
plan=readtable(fullfile(root,'plan.csv'),'TextType','string');assert(height(plan)==11&&numel(unique(plan.case_id))==11);
if refinement,plan=readtable(fullfile(root,'plan_refinement.csv'),'TextType','string');assert(height(plan)==3&&all(plan.group=="refinement"));elseif pilot,plan=plan(ismember(plan.case_id,["nominal_fixed","nominal_controlled","nominal_restart","cold_90"]),:);end
writetable(plan,fullfile(folder,'plan.csv'));R=table();build_ok=false;boundary_build_ok=false;anchor_ok=false;checkpoint_ok=false;
try
 fprintf('P8 %s\n%s\n',folder,version);
 ref=fullfile(root,'reference');source=fullfile(ref,[src '.slx']);
 if ~isfile(source),repo=fileparts(root);source=fullfile(repo,'evidence','host','P3.3','attempt_02',[src '.slx']);ref=fullfile(repo,'P3','3.3','reference');end
 assert(~bdIsLoaded(src),'Close existing source model first');
 assert(strcmp(sha256(source),'dcec1976eb7f487ef9fa2ad1fc7e207429d70ac4d3165439d328fa46cccd1aa8'),'Source SLX SHA mismatch');
 for k={'saturation.csv','superheat_target_cases.csv','nominal_area.txt'},copyfile(fullfile(ref,k{1}),fullfile(folder,k{1}));end
 copyfile(fullfile(root,'p7_reference.csv'),fullfile(folder,'p7_reference.csv'));prior=readtable(fullfile(root,'p7_reference.csv'),'TextType','string');prior=prior(prior.case_id=="nominal_i0_g100",:);assert(height(prior)==1);
 load_system(source);save_system(src,fullfile(folder,[m '.slx']));if bdIsLoaded(src),close_system(src,0);end
 if ~bdIsLoaded(m),load_system(fullfile(folder,[m '.slx']));end
 sat=readtable(fullfile(ref,'saturation.csv'));steady=readtable(fullfile(ref,'superheat_target_cases.csv'),'TextType','string');n=steady(steady.case_id=="nominal",:);assert(height(n)==1);
 A0=str2double(strtrim(fileread(fullfile(ref,'nominal_area.txt'))));mw=get_param(m,'ModelWorkspace');
 for k={'FaultSelection','DemandDrop','ApplianceKind','ApplianceFeedback'},set_param([m '/' k{1}],'Value','0');end
 set_param([m '/ActuationSelection'],'Value','1');set_param([m '/RampRate'],'Value','15');set_param([m '/SpeedFloor'],'Value','2700');set_param([m '/CoordEnable'],'Value','1');
 set_param(m,'SimscapeLogType','all','SimscapeLogName','simlog','SimscapeLogLimitData','off','SimscapeLogDecimation',1,'ReturnWorkspaceOutputs','on','FastRestart','off','LoadInitialState','off','SaveFinalState','off','SaveOperatingPoint','off');
 set_param([m '/ValveGain'],'Interpolate','on','OutputAfterFinalValue','Holding final value');
 for k={'Condenser','Evaporator'},blk=[m '/' k{1}];assert(strcmp(get_param(blk,'nominal_init_2P'),'true')&&strcmp(get_param(blk,'nominal_init_TL'),'true'));end
 % One change only: derive thermal-liquid derivative properties from the existing density table.
 C=struct('candidate','rho_table_same_density','source_sha256',sha256(source));
 for k={'CWater','EWater'}
  b=[m '/' k{1}];before=get_param(b,'rho_parameterization_2D');
  assert(strcmp(before,'foundation.enum.rho_parameterization_2D.rho_beta_alpha'));
  assert(strcmp(get_param(b,'table_dimensions'),'foundation.enum.table_dimensions_TL.two_dimensional'));
  density=get_param(b,'rho_TLU');unit=get_param(b,'rho_TLU_unit');
  prior2=get_param(b,'rho_TLU_2');prior2unit=get_param(b,'rho_TLU_2_unit');
  assert(strcmp(unit,'kg/m^3')&&strcmp(prior2unit,unit),'Unexpected density units');
  invariants={'T_TLU','p_TLU','u_parameterization_2D','u_TLU','cp_TLU','nu_TLU','k_TLU','beta_TLU','alpha_TLU','pT_region_flag'};
  frozen=cellfun(@(x)get_param(b,x),invariants,'UniformOutput',false);
  set_param(b,'rho_parameterization_2D','foundation.enum.rho_parameterization_2D.rho_table');
  set_param(b,'rho_TLU_2',density,'rho_TLU_2_unit',unit);
  after=get_param(b,'rho_parameterization_2D');
  assert(strcmp(after,'foundation.enum.rho_parameterization_2D.rho_table'));
  assert(strcmp(get_param(b,'rho_TLU_2'),density)&&strcmp(get_param(b,'rho_TLU_2_unit'),unit));
  assert(strcmp(get_param(b,'rho_TLU'),density)&&isequal(frozen,cellfun(@(x)get_param(b,x),invariants,'UniformOutput',false)));
  C.(k{1})=struct('before',before,'after',after,'density_identical',true,'other_properties_unchanged',true,'previous_inactive_table_equal',strcmp(prior2,density));
 end
 write_text(fullfile(folder,'property_contract.json'),jsonencode(C,'PrettyPrint',true));
 build_ok=true;
 for j=1:height(plan)
  d=plan(j,:);p=fullfile(folder,char(d.case_id));mkdir(p);
  M=empty_metrics();T=table();message="";last_warning="";warning_id="";warnings=NaN;clock=tic;
  fprintf('CASE_BEGIN %02d/%02d %s\n',j,height(plan),d.case_id);
  try
   if d.group=="control"
    cfg=p8_boundaries(m);write_text(fullfile(folder,'boundary_contract.json'),jsonencode(cfg,'PrettyPrint',true));boundary_build_ok=true;
   end
   stop=d.stop_s; qref=7994.288843+2.08254*(d.rpm-3000);
   assignin(mw,'rpm_profile',[0 3000;stop 3000]);assignin(mw,'area_profile',[0 A0;stop A0]);assignin(mw,'gain_profile',[0 1;stop 1]);assignin(mw,'appliance_ref',[0 qref;stop qref]);
   tt=[0;d.ramp_start_s;d.ramp_start_s+d.ramp_duration_s;stop];
   profiles=[tt [n.tw_c;n.tw_c;n.tw_c+d.sink_delta_K;n.tw_c+d.sink_delta_K] [n.tw_e;n.tw_e;n.tw_e+d.source_delta_K;n.tw_e+d.source_delta_K] [n.mw_c;n.mw_c;n.mw_c*d.cond_flow_factor;n.mw_c*d.cond_flow_factor] [n.mw_e;n.mw_e;n.mw_e*d.evap_flow_factor;n.mw_e*d.evap_flow_factor]];
   writetable(array2table(profiles,'VariableNames',{'t','CTi_target_K','ETi_target_K','Cmi_target_kg_s','Emi_target_kg_s'}),fullfile(p,'boundary_profile.csv'));
   if boundary_build_ok
    assignin(mw,'CTin_profile',profiles(:,[1 2]));assignin(mw,'ETin_profile',profiles(:,[1 3]));
    assignin(mw,'CFlow_profile',profiles(:,[1 4]));assignin(mw,'EFlow_profile',profiles(:,[1 5]));
   end
   set_param(m,'StartTime','0','StopTime',num(stop),'RelTol',num(d.RelTol),'AbsTol',num(d.RelTol/100),'MaxStep',num(d.MaxStep_s));
   if j<=2,save_system(m);copyfile(fullfile(folder,[m '.slx']),fullfile(p,'model.slx'));end
   if d.group=="restart"
    % Full operating point restores discrete and physical states, not only TL targets.
    i=Simulink.SimulationInput(m);i=i.setModelParameter('StopTime','240','SaveFinalState','on','SaveOperatingPoint','on','FinalStateName','p8_final_state');
    lastwarn('');s1=sim(i);[w1,wi1]=lastwarn;wcount1=numel(s1.SimulationMetadata.ExecutionInfo.WarningDiagnostics);
    op=s1.get('p8_final_state');assert(isa(op,'Simulink.op.ModelOperatingPoint'),'Full model operating point unavailable');
    A=p8_trace(s1,sat,0,240);write_trace(A,fullfile(p,'seed_trace.csv'));save(fullfile(p,'operating_point.mat'),'op','-v7.3');clear s1
    i=Simulink.SimulationInput(m);i=i.setInitialState(op);i=i.setModelParameter('StopTime',num(stop));
    lastwarn('');s=sim(i);[w,wi]=lastwarn;warnings=wcount1+numel(s.SimulationMetadata.ExecutionInfo.WarningDiagnostics);
    last_warning=string(w1)+string(w);warning_id=string(wi1)+string(wi);
    B=p8_trace(s,sat,240,stop);write_trace(B,fullfile(p,'restart_trace.csv'));
    write_trace([A(end,:);B(1,:)],fullfile(p,'restart_seam.csv'));T=[A(1:end-1,:);B];
   else
    lastwarn('');s=sim(m,'ReturnWorkspaceOutputs','on');[w,wi]=lastwarn;last_warning=string(w);warning_id=string(wi);
    warnings=numel(s.SimulationMetadata.ExecutionInfo.WarningDiagnostics);T=p8_trace(s,sat,0,stop);
   end
   write_trace(T,fullfile(p,'trace.csv'));assert(all(isfinite(T{:,:}),'all'),'Nonfinite data or outside saturation table');
   M=p8_metrics(T,d,warnings,last_warning);M.initial_inventory_kg=T.cond_mass_kg(1)+T.evap_mass_kg(1);M.inventory_match_ok=abs(M.initial_inventory_kg-prior.initial_inventory_kg)<=.001*prior.initial_inventory_kg;if ~M.inventory_match_ok,M.status="FLAGGED";end
   if refinement || j==1 || d.group=="restart",save(fullfile(p,'raw.mat'),'s','-v7.3');end
   clear s
  catch e
   message=string(e.message);write_text(fullfile(p,'error.txt'),getReport(e,'extended','hyperlinks','off'));M.status="ERROR";
  end
  elapsed_s=toc(clock);row=[d struct2table(M,'AsArray',true) table(warnings,last_warning,warning_id,elapsed_s,message)];
  R=[R;row];writetable(R,fullfile(folder,'cases.csv'));fprintf('CASE_END %s %s %.1f s\n',d.case_id,M.status,elapsed_s);
  if refinement
   % A FLAGGED result is useful; do not promote or stop the other refinements.
   assert(M.status~="ERROR",'Refinement execution failed; inspect evidence');
  elseif j==1
   anchor_ok=M.status=="PASS"&&abs(M.mean_Qc_W-prior.mean_Qc_W)<=20&&abs(M.min_SH_K-prior.min_SH_K)<=.2; fixedTrace=T;
   assert(anchor_ok,'Fixed nominal anchor failed; stop before modifying boundary model');
  elseif j==2
   assert(M.status=="PASS",'Controlled nominal did not pass');
   C=p8_compare(fixedTrace,T,0,stop);write_text(fullfile(folder,'nominal_equivalence.json'),jsonencode(C,'PrettyPrint',true));controlledTrace=T;clear fixedTrace;
   anchor_ok=anchor_ok&&C.ok&&abs(M.mean_Qc_W-R.mean_Qc_W(1))<=20&&abs(M.min_SH_K-R.min_SH_K(1))<=.2;
   assert(anchor_ok,'Controlled nominal equivalence failed; stop before ramps');
  elseif j==3
   assert(M.status=="PASS",'Restart nominal did not pass');
   C=p8_compare(controlledTrace,T,240,stop);W=p8_compare(A,B,240,240);
   write_text(fullfile(folder,'checkpoint_equivalence.json'),jsonencode(struct('trajectory',C,'seam',W),'PrettyPrint',true));
   checkpoint_ok=C.ok&&W.ok&&abs(M.mean_Qc_W-R.mean_Qc_W(2))<=20&&abs(M.min_SH_K-R.min_SH_K(2))<=.2;clear A B controlledTrace;
   assert(checkpoint_ok,'Checkpoint replay failed; stop before ramps');
  end
 end
catch e
 fprintf(2,'Build/campaign error: %s\n',e.message);write_text(fullfile(folder,'build_error.txt'),getReport(e,'extended','hyperlinks','off'));
end
if ~isempty(R),try,p8_plots(R,folder);catch e,write_text(fullfile(folder,'plot_error.txt'),getReport(e,'extended','hyperlinks','off'));end,end
ncase=height(R);pass=0;flag=0;errors=0;if ncase>0,pass=nnz(R.status=="PASS");flag=nnz(R.status=="FLAGGED");errors=nnz(R.status=="ERROR");end
S=struct('tl_candidate',true,'build_ok',build_ok,'boundary_build_ok',boundary_build_ok,'anchor_ok',anchor_ok,'checkpoint_ok',checkpoint_ok,'pilot_only',pilot,'refinement_only',refinement,'expected',height(plan),'attempted',ncase,'pass',pass,'flagged',flag,'errors',errors,'complete_campaign',~refinement&&~pilot&&ncase==11&&errors==0&&anchor_ok&&checkpoint_ok,'qualification_pending_independent_audit',true,'stored_energy_qualified',false,'scope','Native coupled hot-running quasi-steady continuation, no hardware or exact equilibrium claim');
write_text(fullfile(folder,'summary.json'),jsonencode(S,'PrettyPrint',true));disp(S);
diary off;if bdIsLoaded(m),close_system(m,0);end
zip([folder '.zip'],folder);fprintf('Upload evidence: %s.zip\n',folder);
end
function M=empty_metrics()
names={'mean_Qc_W','mean_Qe_W','mean_shaft_W','shaft_COP','mean_SH_K','mean_SC_K','mean_pressure_ratio','mean_Tout_K','mean_discharge_K','mean_area_m2','mean_rpm','min_SH_K','min_SC_K','min_pinchC_K','min_pinchE_K','min_flow_kg_s','hold_min_SH_K','max_p_high_Pa','max_Tout_K','hold_energy_residual_W','hold_energy_rel','hold_Q_drift_rel','hold_SH_drift_K','final_rpm_error','mean_Cmi','mean_Emi','mean_CTi','mean_ETi'};
M=cell2struct(num2cell(nan(size(names))),names,2);M.boundary_ok=false;M.full_physical=false;M.endpoint_physical=false;M.digital=false;M.settled=false;M.status="ERROR";
M.boundary_schedule_ok=false;M.seed_Q_span_rel=NaN;M.seed_SH_span_K=NaN;M.seed_pressure_span_rel=NaN;M.seed_temperature_span_K=NaN;M.seed_u_span_Jkg=NaN;M.seed_mass_span_kg=NaN;M.seed_ok=false;M.inventory_span_kg=NaN;M.inventory_ok=false;M.local_mass_residual_kg=NaN;M.integrated_flux_deviation_J=NaN;M.integrated_flux_tolerance_J=NaN;M.flux_consistent=false;M.local_mass_ok=false;M.gain_ok=false;M.p6_status="ERROR";M.initial_inventory_kg=NaN;M.inventory_match_ok=false;
end
function h=sha256(p)
f=fopen(p,'rb');assert(f>=0);c=onCleanup(@()fclose(f));b=fread(f,Inf,'*uint8');md=java.security.MessageDigest.getInstance('SHA-256');md.update(typecast(b(:),'int8'));h=lower(reshape(dec2hex(typecast(md.digest(),'uint8'),2).',1,[]));
end
function s=num(x),s=sprintf('%.16g',x);end
function write_text(file,s),fid=fopen(file,'w');assert(fid>=0);c=onCleanup(@()fclose(fid));fprintf(fid,'%s',char(s));end %#ok<NASGU>
function write_trace(T,p)
fid=fopen(p,'w');assert(fid>=0);c=onCleanup(@()fclose(fid));fprintf(fid,'%s\n',strjoin(T.Properties.VariableNames,','));fmt=[repmat('%.17g,',1,width(T)-1) '%.17g\n'];fprintf(fid,fmt,T{:,:}.');
end
