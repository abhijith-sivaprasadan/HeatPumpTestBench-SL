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
def plancheck(plan):
    assert len(plan)==42 and plan.case_id.is_unique
    t=plan[plan.group=='temperature'];f=plan[plan.group=='flow']
    assert len(t)==27 and len(f)==8
    assert set(zip(t.rpm,t.sink_delta_K,t.source_delta_K))=={(r,c,e) for r in (2700,2850,3000) for c in (-2,0,2) for e in (-2,0,2)}
    assert set(zip(f.cond_flow_factor,f.evap_flow_factor))=={(c,e) for c in (.9,1,1.1) for e in (.9,1,1.1) if (c,e)!=(1,1)}
    assert (f.rpm==2850).all() and (f[['sink_delta_K','source_delta_K']]==0).all().all()
    assert (t[['cond_flow_factor','evap_flow_factor']]==1).all().all()
    assert len(plan[plan.group=='tight'])==5 and len(plan[plan.group=='long'])==2
    for _,r in plan[plan.group.isin(['tight','long'])].iterrows():
        p=plan.set_index('case_id').loc[r.parent]
        assert all(r[k]==p[k] for k in ['rpm','sink_delta_K','source_delta_K','cond_flow_factor','evap_flow_factor'])
        assert (r.RelTol,r.MaxStep_s,r.stop_s)==((1e-8,.01,320) if r.group=='tight' else (1e-6,.05,480))
def audit(folder):
    expected=pd.read_csv(ROOT/'plan.csv',keep_default_na=False);plancheck(expected)
    plan=pd.read_csv(folder/'plan.csv',keep_default_na=False)
    summary=json.loads((folder/'summary.json').read_text())
    target=expected
    if summary['pilot_only']:
        target=expected[expected.case_id.isin(['T_3000_z_z','T_2850_p2_z','T_2850_z_m2','T_3000_z_z_tight'])]
    pd.testing.assert_frame_equal(plan.reset_index(drop=True),target.reset_index(drop=True),check_dtype=False)
    # Verify the exported reference fixtures, even in a standalone package.
    ref=ROOT/'reference'
    if not ref.is_dir():ref=ROOT.parent/'P3/3.3/reference'
    for name in ['saturation.csv','superheat_target_cases.csv','nominal_area.txt']:
        assert (ref/name).read_bytes()==(folder/name).read_bytes(),name
    sat=pd.read_csv(folder/'saturation.csv')
    R=pd.read_csv(folder/'cases.csv',keep_default_na=False,na_values=['NaN'])
    assert R.case_id.is_unique and list(R.case_id)==list(plan.case_id[:len(R)]) and summary['attempted']==len(R)
    for k in plan.columns:
        if k not in ('case_id','group','parent'):np.testing.assert_allclose(R[k],plan[k].iloc[:len(R)],rtol=1e-12)
        else:assert list(R[k])==list(plan[k].iloc[:len(R)])
    counts=R.status.value_counts().to_dict()
    assert all(summary[k]==counts.get(s,0) for k,s in [('pass','PASS'),('flagged','FLAGGED'),('errors','ERROR')])
    trace_rows=0
    for _,d in R.iterrows():
        p=folder/d.case_id
        if d.status=='ERROR':
            assert (p/'error.txt').is_file(),d.case_id
            continue
        T=pd.read_csv(p/'trace.csv',float_precision='round_trip');trace_rows+=len(T);m=calc(T,d,sat)
        for k,v in m.items():
            if isinstance(v,bool):assert boolv(d[k])==v,(d.case_id,k,v,d[k])
            else:np.testing.assert_allclose(float(d[k]),v,rtol=2e-7,atol=2e-5,err_msg=f'{d.case_id} {k}')
        status='PASS' if all(m[k] for k in ['full_physical','endpoint_physical','digital','settled','boundary_ok']) else 'FLAGGED'
        assert d.status==status,(d.case_id,status,d.status)
    r=R.set_index('case_id');pairs=[]
    for _,d in R[R.group.isin(['tight','long'])].iterrows():
        if d.parent not in r.index:continue
        p=r.loc[d.parent];result={'case_id':d.case_id,'parent':d.parent,'status':d.status,'parent_status':p.status,'classification_match':d.status==p.status}
        if d.status!='ERROR' and p.status!='ERROR':
            result.update(delta_Q_W=abs(d.mean_Qc_W-p.mean_Qc_W),delta_COP=abs(d.shaft_COP-p.shaft_COP),delta_hold_SH_K=abs(d.mean_SH_K-p.mean_SH_K),delta_min_SH_K=abs(d.min_SH_K-p.min_SH_K))
            result['repeatability_screen']=bool(result['classification_match'] and result['delta_Q_W']<=20 and result['delta_COP']<=.02 and result['delta_hold_SH_K']<=.2 and (d.group=='long' or result['delta_min_SH_K']<=.2))
        else:result['repeatability_screen']=False
        pairs.append(result)
    anchor=r.loc['T_3000_z_z'] if 'T_3000_z_z' in r.index else None
    anchor_ok=bool(anchor is not None and anchor.status=='PASS' and abs(anchor.mean_Qc_W-7994.288843)<=20)
    # Repeated cold case may have reproducible FLAGGED status, never a feasible point.
    report=dict(pilot=summary['pilot_only'],expected=len(plan),attempted=len(R),counts=counts,trace_rows=trace_rows,nominal_anchor_ok=anchor_ok,pairs=pairs,all_pairs_repeatable=len(pairs)==7 and all(x['repeatability_screen'] for x in pairs),full_matrix_executed=not summary['pilot_only'] and len(R)==42 and counts.get('ERROR',0)==0,scope='CSV arithmetic/trace audit; review original warnings and native traces before scoped claims; no hardware validity')
    return report
if __name__=='__main__':
    a=argparse.ArgumentParser();a.add_argument('folder',type=Path,nargs='?');a.add_argument('--check-plan',action='store_true');args=a.parse_args()
    if args.check_plan:plancheck(pd.read_csv(ROOT/'plan.csv',keep_default_na=False));print('PASS: 42 design points and repeat pairs')
    else:
        if not args.folder:a.error('Provide extracted run directory or --check-plan')
        result=audit(args.folder);print(json.dumps(result,indent=2));(args.folder/'independent_audit.json').write_text(json.dumps(result,indent=2)+'\n')
