"""Independent audit of native P6 exported traces; no MATLAB execution.
Usage: python P6/python/audit_p6.py /path/to/extracted/run_...
"""
from pathlib import Path
import argparse, json, numpy as np, pandas as pd
ROOT=Path(__file__).resolve().parents[1]
def boolv(x):
    return str(x).lower() in ('true','1','1.0')
def avg(t,x,a,b):
    # Fixed window endpoints included by MATLAB's 0.05 s grid.
    i=(t>=a)&(t<=b);return float(np.trapezoid(x[i],t[i])/(t[i][-1]-t[i][0])) if hasattr(np,'trapezoid') else float(np.trapz(x[i],t[i])/(t[i][-1]-t[i][0]))
def calc(T,d,sat):
    t=T.t.to_numpy();stop=d.stop_s
    assert np.isfinite(T.to_numpy()).all() and t[0]==0 and abs(t[-1]-stop)<1e-7 and np.all(np.diff(t)>0)
    sh=T.T1-np.interp(T.p1,sat.p_Pa,sat.T_sat_K,left=np.nan,right=np.nan)
    sc=np.interp(T.p3,sat.p_Pa,sat.T_sat_K,left=np.nan,right=np.nan)-T.T3
    qc=T.Cfo-T.Cfi;qe=T.Efi-T.Efo;shaft=T.omega*T.torque;rpm=T.omega*60/(2*np.pi)
    pc=np.minimum(T.T2-T.CTo,T.T3-T.CTi);pe=np.minimum(T.ETi-T.T1,T.ETo-T.T4)
    for k,v in dict(SH=sh,SC=sc,Qc=qc,Qe=qe,shaft=shaft,rpm=rpm,pinchC=pc,pinchE=pe).items():
        np.testing.assert_allclose(T[k],v,rtol=2e-8,atol=2e-6,err_msg=k)
    def h(x):return avg(t,np.asarray(x),stop-30,stop)
    def a(x):return avg(t,np.asarray(x),stop-60,stop-30)
    hold=t>=stop-30
    m=dict(mean_Qc_W=h(qc),mean_Qe_W=h(qe),mean_shaft_W=h(shaft),shaft_COP=h(qc)/h(shaft),mean_SH_K=h(sh),mean_SC_K=h(sc),mean_pressure_ratio=h(T.p2/T.p1),mean_Tout_K=h(T.CTo),mean_discharge_K=h(T.T2),mean_area_m2=h(T.area_applied),mean_rpm=h(rpm),min_SH_K=float(sh.min()),min_SC_K=float(sc.min()),min_pinchC_K=float(pc.min()),min_pinchE_K=float(pe.min()),min_flow_kg_s=float(T[['m1','m2','m3','m4']].min().min()),hold_min_SH_K=float(sh[hold].min()),max_p_high_Pa=float(T.p2.max()),max_Tout_K=float(T.CTo.max()),hold_energy_residual_W=h(qc)-h(qe)-h(shaft),hold_Q_drift_rel=abs(h(qc)-a(qc))/max(abs(h(qc)),1),hold_SH_drift_K=abs(h(sh)-a(sh)),final_rpm_error=float(abs(rpm[hold]-d.rpm).max()),mean_Cmi=h(T.Cmi),mean_Emi=h(T.Emi),mean_CTi=h(T.CTi),mean_ETi=h(T.ETi))
    m['hold_energy_rel']=abs(m['hold_energy_residual_W'])/max(abs(h(qc)),1)
    good=(sh>=3)&(sc>0)&(pc>0)&(pe>0)&(T[['m1','m2','m3','m4']]>0).all(axis=1)&(T.p1>0)&(T.p2>T.p1)&(T.p2<1200000)&(T.CTo<328.15)&(T.Cmi>=.30)&(T.Emi>0)
    m['full_physical']=bool(good.all() and d.warnings==0 and not str(d.last_warning).strip())
    m['endpoint_physical']=bool(good[hold].all() and ((qc[hold]>0)&(qe[hold]>0)&(shaft[hold]>0)).all())
    tt=np.arange(stop+1);ix=np.searchsorted(t,tt,side='right')-1
    assert (ix>=0).all()
    cmd=T.sv_applied.to_numpy()[ix];mode=np.where(tt>=150,2,np.where(tt>=120,1,0))
    m['digital']=bool(np.all(T.sv_mode.to_numpy()[ix]==mode) and np.all(T.sv_fault.to_numpy()[ix]==0) and np.all(T.sv_permit.to_numpy()[ix]==(mode==2)) and np.all(T.sv_pump.to_numpy()[ix]==np.isin(mode,[1,2])) and np.all((cmd>=2700-1e-6)&(cmd<=3000+1e-6)) and np.max(np.abs(np.diff(cmd)))<=15+1e-6 and np.max(np.abs(np.interp(tt,t,rpm)-cmd))<=1 and np.all(abs(cmd[tt<=160]-3000)<=1e-6))
    m['boundary_ok']=bool(abs(m['mean_Cmi']/(.3827751196172249*d.cond_flow_factor)-1)<=.01 and abs(m['mean_Emi']/(.3099460581274049*d.evap_flow_factor)-1)<=.01 and abs(m['mean_CTi']-(303.15+d.sink_delta_K))<=.2 and abs(m['mean_ETi']-(285.15+d.source_delta_K))<=.2)
    m['settled']=bool(m['hold_Q_drift_rel']<=.005 and m['hold_SH_drift_K']<=.2 and m['hold_energy_rel']<=.01 and m['final_rpm_error']<=1)
    return m
