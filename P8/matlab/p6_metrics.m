function M=p6_metrics(T,d,warnings,last_warning)
% All-run screens versus separate endpoint screen; no storage or safety claim.
t=T.t; stop=d.stop_s; assert(t(1)==0 && abs(t(end)-stop)<1e-7);
h=t>=stop-30; a=t>=stop-60 & t<=stop-30;
assert(nnz(h)>1 && nnz(a)>1);
avg=@(x,i) trapz(t(i),x(i))/(t(find(i,1,'last'))-t(find(i,1,'first')));
M.mean_Qc_W=avg(T.Qc,h); M.mean_Qe_W=avg(T.Qe,h); M.mean_shaft_W=avg(T.shaft,h);
M.shaft_COP=M.mean_Qc_W/M.mean_shaft_W;
M.mean_SH_K=avg(T.SH,h); M.mean_SC_K=avg(T.SC,h);
M.mean_pressure_ratio=avg(T.p2./T.p1,h);
M.mean_Tout_K=avg(T.CTo,h); M.mean_discharge_K=avg(T.T2,h);
M.mean_area_m2=avg(T.area_applied,h); M.mean_rpm=avg(T.rpm,h);
M.min_SH_K=min(T.SH);M.min_SC_K=min(T.SC);
M.min_pinchC_K=min(T.pinchC);M.min_pinchE_K=min(T.pinchE);
M.min_flow_kg_s=min(min(T{:,{'m1','m2','m3','m4'}}));
M.hold_min_SH_K=min(T.SH(h));
M.max_p_high_Pa=max(T.p2); M.max_Tout_K=max(T.CTo);
M.hold_energy_residual_W=M.mean_Qc_W-M.mean_Qe_W-M.mean_shaft_W;
M.hold_energy_rel=abs(M.hold_energy_residual_W)/max(abs(M.mean_Qc_W),1);
M.hold_Q_drift_rel=abs(M.mean_Qc_W-avg(T.Qc,a))/max(abs(M.mean_Qc_W),1);
M.hold_SH_drift_K=abs(M.mean_SH_K-avg(T.SH,a));
M.final_rpm_error=max(abs(T.rpm(h)-d.rpm));
M.mean_Cmi=avg(T.Cmi,h); M.mean_Emi=avg(T.Emi,h); M.mean_CTi=avg(T.CTi,h); M.mean_ETi=avg(T.ETi,h);
M.boundary_ok=abs(M.mean_Cmi/(.3827751196172249*d.cond_flow_factor)-1)<=.01 && abs(M.mean_Emi/(.3099460581274049*d.evap_flow_factor)-1)<=.01 && abs(M.mean_CTi-(303.15+d.sink_delta_K))<=.2 && abs(M.mean_ETi-(285.15+d.source_delta_K))<=.2;
good=T.SH>=3 & T.SC>0 & T.pinchC>0 & T.pinchE>0 & T.m1>0 & T.m2>0 & T.m3>0 & T.m4>0 & T.p1>0 & T.p2>T.p1 & T.p2<1200000 & T.CTo<328.15 & T.Cmi>=.30 & T.Emi>0;
M.full_physical=all(good) && warnings==0 && strlength(last_warning)==0;
M.endpoint_physical=all(good(h)) && all(T.Qc(h)>0 & T.Qe(h)>0 & T.shaft(h)>0);
% Evaluate actual digital samples, not interpolation of supervisor states.
tt=(0:stop)'; mode=zeros(size(tt));mode(tt>=120)=1;mode(tt>=150)=2;
cmd=interp1(t,T.sv_applied,tt,'previous');actual=interp1(t,T.rpm,tt,'linear');
M.digital=all(interp1(t,T.sv_mode,tt,'previous')==mode & interp1(t,T.sv_fault,tt,'previous')==0 & interp1(t,T.sv_permit,tt,'previous')==double(mode==2) & interp1(t,T.sv_pump,tt,'previous')==double(ismember(mode,[1 2]))) && all(cmd>=2700-1e-6 & cmd<=3000+1e-6) && max(abs(diff(cmd)))<=15+1e-6 && max(abs(actual-cmd))<=1 && all(abs(cmd(tt<=160)-3000)<=1e-6);
M.settled=M.hold_Q_drift_rel<=.005 && M.hold_SH_drift_K<=.2 && M.hold_energy_rel<=.01 && M.final_rpm_error<=1;
M.status="FLAGGED";
if M.full_physical && M.endpoint_physical && M.digital && M.settled && M.boundary_ok,M.status="PASS";end
end
