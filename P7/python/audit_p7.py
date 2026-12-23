"""Audit P7 trace arithmetic, interventions, baseline reproduction and factorial contrasts."""
from pathlib import Path
import argparse,json
import numpy as np,pandas as pd
from p6_trace_reference import calc,boolv
ROOT=Path(__file__).resolve().parents[1]
PILOT=['nominal_i0_g100','nominal_i1_g100','cold_i0_g100','cold_i1_g96']
def plancheck(P):
    assert len(P)==26 and P.case_id.is_unique
    base=P[P.group=='factorial'];tight=P[P.group=='tight']
    assert len(base)==24 and len(tight)==2
    for b in ['nominal','cold','approach','lowflow']:
        d=base[base.boundary==b]
        assert set(zip(d.water_init,d.gain_initial))=={(i,g) for i in [0,1] for g in [.96,1,1.04]}
        assert d.p6_case.nunique()==1
        assert (d.rpm==2850).all() and (d.RelTol==1e-6).all() and (d.MaxStep_s==.05).all() and (d.stop_s==320).all()
    for _,d in tight.iterrows():
        p=base.set_index('case_id').loc[d.parent]
        for k in ['boundary','p6_case','water_init','gain_initial','rpm','sink_delta_K','source_delta_K','cond_flow_factor','evap_flow_factor','stop_s']:assert d[k]==p[k]
        assert d.RelTol==1e-8 and d.MaxStep_s==.01
def extra(T,d):
    t=T.t.to_numpy();stop=d.stop_s
    gain=np.interp(t,[0,10,60,stop],[d.gain_initial,d.gain_initial,1,1])
    np.testing.assert_allclose(T.gain_expected,gain,rtol=1e-12)
    ix=np.isin(t,np.arange(stop+1));assert ix.sum()==stop+1
    err=float(np.max(abs(T.area_applied[ix]/T.area_command[ix]-gain[ix])))
    mass=T.cond_mass_kg+T.evap_mass_kg
    tc=303.15+d.sink_delta_K+(308.150289682078-303.15)/d.cond_flow_factor
    te=285.15+d.source_delta_K+(280.172200939969-285.15)/d.evap_flow_factor
    return dict(gain_error=err,gain_ok=err<=1e-5,initial_inventory_kg=float(mass.iloc[0]),inventory_span_kg=float(mass.max()-mass.min()),inventory_consistent=bool(mass.max()-mass.min()<=1e-6 and (T.cond_mass_kg>0).all() and (T.evap_mass_kg>0).all()),initial_CTo_K=float(T.CTo.iloc[0]),initial_ETo_K=float(T.ETo.iloc[0]),water_target_ok=bool(d.water_init==0 or (abs(T.CTo.iloc[0]-tc)<=.2 and abs(T.ETo.iloc[0]-te)<=.2)))
def audit(folder):
    expected=pd.read_csv(ROOT/'plan.csv',keep_default_na=False);plancheck(expected)
    S=json.loads((folder/'summary.json').read_text())
    target=expected[expected.case_id.isin(PILOT)] if S['pilot_only'] else expected
    P=pd.read_csv(folder/'plan.csv',keep_default_na=False)
    pd.testing.assert_frame_equal(P.reset_index(drop=True),target.reset_index(drop=True),check_dtype=False)
    ref=ROOT/'reference'
    if not ref.is_dir():ref=ROOT.parent/'P3/3.3/reference'
    for name in ['saturation.csv','superheat_target_cases.csv','nominal_area.txt']:
        assert (ref/name).read_bytes()==(folder/name).read_bytes(),name
    assert (ROOT/'p6_reference.csv').read_bytes()==(folder/'p6_reference.csv').read_bytes()
    sat=pd.read_csv(folder/'saturation.csv');old=pd.read_csv(ROOT/'p6_reference.csv').set_index('case_id')
    R=pd.read_csv(folder/'cases.csv',keep_default_na=False,na_values=['NaN'])
    assert list(R.case_id)==list(P.case_id[:len(R)]) and R.case_id.is_unique and S['attempted']==len(R)
    for k in P.columns:
        if k not in ['case_id','group','boundary','p6_case','parent']:np.testing.assert_allclose(R[k],P[k].iloc[:len(R)],rtol=1e-12)
        else:assert list(R[k])==list(P[k].iloc[:len(R)])
    counts=R.status.value_counts().to_dict()
    assert all(S[k]==counts.get(s,0) for k,s in [('pass','PASS'),('flagged','FLAGGED'),('errors','ERROR')])
    trace_rows=0;diagnostics=[]
    for _,d in R.iterrows():
        p=folder/d.case_id
        if d.status=='ERROR':assert (p/'error.txt').is_file();continue
        T=pd.read_csv(p/'trace.csv',float_precision='round_trip');trace_rows+=len(T)
        m=calc(T,d,sat);m.update(extra(T,d))
        for k,v in m.items():
            if isinstance(v,bool):assert boolv(d[k])==v,(d.case_id,k,v,d[k])
            else:np.testing.assert_allclose(float(d[k]),v,rtol=2e-7,atol=2e-5,err_msg=f'{d.case_id} {k}')
        p6='PASS' if all(m[k] for k in ['full_physical','endpoint_physical','digital','settled','boundary_ok']) else 'FLAGGED'
        status='PASS' if p6=='PASS' and all(m[k] for k in ['gain_ok','inventory_consistent','water_target_ok']) else 'FLAGGED'
        assert (d.p6_status,d.status)==(p6,status),(d.case_id,p6,status,d.status)
        cfg=pd.read_csv(p/'initialization_settings.csv')
        assert len(cfg)==2 and list(cfg.block)==['Condenser','Evaporator']
        assert all(boolv(v)==(d.water_init==0) for v in cfg.nominal_init_TL)
        if d.water_init:
            np.testing.assert_allclose(cfg.T_init_K,[303.15+d.sink_delta_K+(308.150289682078-303.15)/d.cond_flow_factor,285.15+d.source_delta_K+(280.172200939969-285.15)/d.evap_flow_factor],atol=1e-8)
            np.testing.assert_allclose(cfg.p_init_MPa,.19995,atol=1e-10)
        good=(T.SH>=3)&(T.SC>0)&(T.pinchC>0)&(T.pinchE>0)&(T[['m1','m2','m3','m4']]>0).all(axis=1)&(T.p1>0)&(T.p2>T.p1)&(T.p2<1200000)&(T.CTo<328.15)&(T.Cmi>=.30)&(T.Emi>0)
        first=float(T.loc[~good,'t'].min()) if (~good).any() else None
        diagnostics.append(dict(case_id=d.case_id,first_physical_cross_s=first,final_fault=int(T.sv_fault.iloc[-1]),final_speed_rpm=float(T.sv_applied.iloc[-1])))
    lookup=R.set_index('case_id');baselines=[];contrasts=[];pairs=[]
    for _,d in R.iterrows():
        if d.status=='ERROR':continue
        if d.water_init==0 and d.gain_initial==1 and d.group=='factorial':
            p=old.loc[d.p6_case];q=abs(d.mean_Qc_W-p.mean_Qc_W);sh=abs(d.min_SH_K-p.min_SH_K)
            baselines.append(dict(case_id=d.case_id,p6_case=d.p6_case,same_class=d.p6_status==p.status,delta_Q_W=q,delta_min_SH_K=sh,matched=bool(d.p6_status==p.status and q<=20 and sh<=.2 and boolv(d.gain_ok) and boolv(d.inventory_consistent))))
        baseid=d.boundary+'_i0_g100'
        if baseid in lookup.index and lookup.loc[baseid].status!='ERROR' and d.case_id!=baseid:
            p=lookup.loc[baseid];mass_delta=abs(d.initial_inventory_kg-p.initial_inventory_kg)
            contrasts.append(dict(case_id=d.case_id,baseline=baseid,baseline_status=p.status,status=d.status,delta_min_SH_K=d.min_SH_K-p.min_SH_K,delta_min_pinchE_K=d.min_pinchE_K-p.min_pinchE_K,initial_inventory_delta_kg=mass_delta,inventory_matched=bool(mass_delta<=.001*p.initial_inventory_kg and boolv(d.inventory_consistent) and boolv(p.inventory_consistent))))
        if d.group=='tight' and d.parent in lookup.index and lookup.loc[d.parent].status!='ERROR':
            p=lookup.loc[d.parent];q=abs(d.mean_Qc_W-p.mean_Qc_W);sh=abs(d.min_SH_K-p.min_SH_K);pinch=abs(d.min_pinchE_K-p.min_pinchE_K);mass=abs(d.initial_inventory_kg-p.initial_inventory_kg)
            pairs.append(dict(case_id=d.case_id,parent=d.parent,delta_Q_W=q,delta_min_SH_K=sh,delta_min_pinchE_K=pinch,delta_initial_mass_kg=mass,repeatable=bool(d.status==p.status and q<=20 and sh<=.2 and pinch<=.2 and mass<=.001*p.initial_inventory_kg)))
    return dict(pilot=S['pilot_only'],expected=len(P),attempted=len(R),counts=counts,trace_rows=trace_rows,baseline_comparisons=baselines,contrasts=contrasts,repeat_pairs=pairs,diagnostics=diagnostics,complete=not S['pilot_only'] and len(R)==26 and counts.get('ERROR',0)==0,scope='Exploratory initialization and temporary area-gain intervention; modeled HX inventory only, not hardware charge or safety.')
if __name__=='__main__':
    a=argparse.ArgumentParser();a.add_argument('folder',type=Path,nargs='?');a.add_argument('--check-plan',action='store_true');args=a.parse_args()
    if args.check_plan:plancheck(pd.read_csv(ROOT/'plan.csv',keep_default_na=False));print('PASS: 24 factorial cases and two fixed refinement repeats')
    else:
        if not args.folder:a.error('Provide extracted run directory or --check-plan')
        r=audit(args.folder);print(json.dumps(r,indent=2));(args.folder/'independent_audit.json').write_text(json.dumps(r,indent=2)+'\n')
