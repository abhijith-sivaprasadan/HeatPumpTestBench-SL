"""Independent audit of P8 host exports. No MATLAB execution."""
from pathlib import Path
import argparse,json,hashlib
import numpy as np,pandas as pd
from p6_trace_reference import calc as p6_calc,boolv
ROOT=Path(__file__).resolve().parents[1]
PILOT=['nominal_fixed','nominal_controlled','nominal_restart','cold_90']
EXTRA_GATES=['boundary_schedule_ok','seed_ok','inventory_ok','flux_consistent','local_mass_ok','gain_ok','inventory_match_ok']
LIMITS={'Qc':20,'SH':.2,'SC':.2,'p1':1000,'p2':2000,'CTo':.2,'ETo':.2,'cond_mass_kg':1e-4,'evap_mass_kg':1e-4,'area_applied':3e-8,'rpm':1}
def plancheck(p):
    assert len(p)==11 and p.case_id.is_unique
    assert list(p.case_id[:3])==PILOT[:3]
    assert set(zip(p[p.group=='ramp'].sink_delta_K,p[p.group=='ramp'].source_delta_K,p[p.group=='ramp'].cond_flow_factor,p[p.group=='ramp'].evap_flow_factor,p[p.group=='ramp'].ramp_duration_s))=={(s,e,c,f,r) for s,e,c,f in [(0,-2,1,1),(-2,2,1,1),(0,0,.9,.9)] for r in [30,90]}
    assert (p.ramp_start_s==240).all() and (p.stop_s==420).all() and (p.rpm==2850).all()
    tight=p[p.group=='tight'];assert set(tight.parent)=={'cold_90','approach_90'} and (tight.RelTol==1e-8).all() and (tight.MaxStep_s==.01).all()
    assert (p[p.group!='tight'].RelTol==1e-6).all() and (p[p.group!='tight'].MaxStep_s==.05).all()
    for r in tight.itertuples():
        a=p.set_index('case_id').loc[r.parent]
        assert all(getattr(r,k)==a[k] for k in ['rpm','sink_delta_K','source_delta_K','cond_flow_factor','evap_flow_factor','ramp_start_s','ramp_duration_s','stop_s'])
def cum(t,x):
    x=np.asarray(x);return np.r_[0,np.cumsum(np.diff(t)*(x[1:]+x[:-1])/2)]
def targets(t,d):
    r=np.clip((np.asarray(t)-d.ramp_start_s)/d.ramp_duration_s,0,1)
    return dict(CTi=303.15+r*d.sink_delta_K,ETi=285.15+r*d.source_delta_K,Cmi=.3827751196172249*(1+r*(d.cond_flow_factor-1)),Emi=.3099460581274049*(1+r*(d.evap_flow_factor-1)))
def extra(T,d):
    t=T.t.to_numpy();ix=np.isin(t,np.arange(d.stop_s+1));assert ix.sum()==d.stop_s+1
    tg=targets(t[ix],d)
    x={}
    x['boundary_schedule_ok']=bool(all(np.all(abs(T[k][ix]-v)<=.2) if k.endswith('Ti') else np.all(abs(T[k][ix]/v-1)<=.01) for k,v in tg.items()))
    h=T[t>=210];h=h[h.t<=240];assert len(h)>1
    span=lambda k:float(np.ptp(h[k]))
    x.update(seed_Q_span_rel=span('Qc')/max(abs(h.Qc.mean()),1),seed_SH_span_K=span('SH'),seed_pressure_span_rel=max(span(k)/h[k].mean() for k in ['p1','p2']),
    seed_temperature_span_K=max(span(k) for k in ['T1','T2','T3','T4','CTo','ETo','c_water_T_A','c_water_T_B','e_water_T_A','e_water_T_B']),
    seed_u_span_Jkg=max(span(k) for k in T if k.endswith(('_u_A','_u_B'))),seed_mass_span_kg=max(span(k) for k in ['c_ref_mass','e_ref_mass','c_water_mass','e_water_mass']))
    x['seed_ok']=bool(all(x[k]<=l for k,l in [('seed_Q_span_rel',.005),('seed_SH_span_K',.2),('seed_pressure_span_rel',.002),('seed_temperature_span_K',.2),('seed_u_span_Jkg',200),('seed_mass_span_kg',1e-4)]) and ((h.SH>=3)&(h.SC>0)&(h.pinchC>0)&(h.pinchE>0)&(abs(h.rpm-d.rpm)<=1)).all())
    np.testing.assert_allclose(T.cond_mass_kg,T.c_ref_mass,rtol=0,atol=1e-12);np.testing.assert_allclose(T.evap_mass_kg,T.e_ref_mass,rtol=0,atol=1e-12)
    x['inventory_span_kg']=float(np.ptp(T.c_ref_mass+T.e_ref_mass));x['inventory_ok']=bool(x['inventory_span_kg']<=1e-6 and (T[['c_ref_mass','e_ref_mass']]>0).all().all())
    power=np.zeros(len(t));res=0.
    for q in ['c_ref','c_water','e_ref','e_water']:
        mass=T[q+'_mass'].to_numpy();assert (mass>0).all()
        res=max(res,float(np.max(abs(mass-mass[0]-cum(t,T[q+'_mdot_A']+T[q+'_mdot_B'])))))
        power+=T[q+'_Phi_A']+T[q+'_Phi_B']+T[q+'_Q']
    I=cum(t,T.Qe+T.shaft-T.Qc);J=cum(t,power)
    x.update(local_mass_residual_kg=res,integrated_flux_deviation_J=float(np.max(abs(I-J))),integrated_flux_tolerance_J=max(10.,.01*float(np.max(abs(I)))))
    x['flux_consistent']=x['integrated_flux_deviation_J']<=x['integrated_flux_tolerance_J'];x['local_mass_ok']=res<=1e-6
    x['gain_ok']=bool(np.max(abs(T.area_applied[ix]/T.area_command[ix]-1))<=1e-5)
    return x
def compare(A,B,start,stop):
    t=np.arange(round((stop-start)/.05)+1)*.05+start
    x={k:float(np.max(abs(np.interp(t,A.t,A[k])-np.interp(t,B.t,B[k])))) for k in LIMITS}
    x['ok']=all(x[k]<=v for k,v in LIMITS.items());return x
def audit(folder):
    expected=pd.read_csv(ROOT/'plan.csv',keep_default_na=False);plancheck(expected)
    S=json.loads((folder/'summary.json').read_text())
    if S.get('refinement_only'):
        expected=pd.read_csv(ROOT/'plan_refinement.csv',keep_default_na=False)
        assert len(expected)==3 and expected.case_id.is_unique
        assert set(zip(expected.RelTol,expected.MaxStep_s))=={(1e-8,.05),(1e-6,.01),(1e-8,.01)}
        assert (expected.group=='refinement').all() and (expected.parent=='nominal_fixed').all()
        assert (expected[['sink_delta_K','source_delta_K']]==0).all().all() and (expected[['cond_flow_factor','evap_flow_factor']]==1).all().all()
        assert (expected.rpm==2850).all() and (expected.stop_s==420).all() and (expected.ramp_start_s==240).all()
    elif S['pilot_only']:expected=expected[expected.case_id.isin(PILOT)]
    plan=pd.read_csv(folder/'plan.csv',keep_default_na=False);pd.testing.assert_frame_equal(plan.reset_index(drop=True),expected.reset_index(drop=True),check_dtype=False)
    ref=ROOT/'reference'
    if not ref.is_dir():ref=ROOT.parent/'P3/3.3/reference'
    for k in ['saturation.csv','superheat_target_cases.csv','nominal_area.txt']:assert (ref/k).read_bytes()==(folder/k).read_bytes()
    assert (ROOT/'p7_reference.csv').read_bytes()==(folder/'p7_reference.csv').read_bytes()
    sat=pd.read_csv(folder/'saturation.csv');prior=pd.read_csv(folder/'p7_reference.csv').set_index('case_id').loc['nominal_i0_g100']
    if not (folder/'cases.csv').exists():
        assert S['attempted']==0 and (folder/'build_error.txt').is_file()
        return dict(complete=False,attempted=0,counts={},scope='Build failure; no qualified P8 result')
    R=pd.read_csv(folder/'cases.csv',keep_default_na=False,na_values=['NaN'])
    for k in plan:
        if k in ['case_id','group','parent']:assert list(R[k])==list(plan[k].iloc[:len(R)])
        else:np.testing.assert_allclose(R[k],plan[k].iloc[:len(R)])
    counts=R.status.value_counts().to_dict();assert len(R)==S['attempted']
    assert all(S[k]==counts.get(s,0) for k,s in [('pass','PASS'),('flagged','FLAGGED'),('errors','ERROR')])
    tables={};results=[];n=0
    for d in R.itertuples():
        p=folder/d.case_id
        if d.status=='ERROR':assert (p/'error.txt').is_file();continue
        T=pd.read_csv(p/'trace.csv',float_precision='round_trip');n+=len(T);tables[d.case_id]=T
        a=p6_calc(T,d,sat);b=extra(T,d)
        b['initial_inventory_kg']=float(T.cond_mass_kg.iloc[0]+T.evap_mass_kg.iloc[0])
        b['inventory_match_ok']=abs(b['initial_inventory_kg']-prior.initial_inventory_kg)<=.001*prior.initial_inventory_kg
        prof=pd.read_csv(p/'boundary_profile.csv');np.testing.assert_allclose(prof.t,[0,240,240+d.ramp_duration_s,420])
        for k,v in targets(prof.t,d).items():
            col={'CTi':'CTi_target_K','ETi':'ETi_target_K','Cmi':'Cmi_target_kg_s','Emi':'Emi_target_kg_s'}[k]
            np.testing.assert_allclose(prof[col],v,rtol=1e-12)
        phys=all(a[k] for k in ['full_physical','endpoint_physical','digital','settled','boundary_ok'])
        assert d.p6_status==('PASS' if phys else 'FLAGGED')
        assert d.status==('PASS' if phys and all(b[k] for k in EXTRA_GATES) else 'FLAGGED')
        for k,v in (a|b).items():
            if isinstance(v,(bool,np.bool_)):assert boolv(getattr(d,k))==v,(d.case_id,k)
            else:np.testing.assert_allclose(getattr(d,k),v,rtol=2e-6,atol=1e-10 if k in ['local_mass_residual_kg','inventory_span_kg','seed_mass_span_kg'] else 2e-5,err_msg=f'{d.case_id}: {k}')
        good=(T.SH>=3)&(T.SC>0)&(T.pinchC>0)&(T.pinchE>0)&(T[['m1','m2','m3','m4']]>0).all(axis=1)&(T.p1>0)&(T.p2>T.p1)&(T.p2<1200000)&(T.CTo<328.15)&(T.Cmi>=.30)&(T.Emi>0)
        mass_detail={}
        for q in ['c_ref','c_water','e_ref','e_water']:
            m=T[q+'_mass'].to_numpy();t=T.t.to_numpy();r=m-m[0]-cum(t,T[q+'_mdot_A']+T[q+'_mdot_B'])
            i=int(np.argmax(abs(r)));mass_detail[q]=dict(max_abs_residual_kg=float(abs(r[i])),peak_time_s=float(t[i]),final_signed_residual_kg=float(r[-1]))
        results.append(dict(local_mass_details=mass_detail,case_id=d.case_id,status=d.status,first_sampled_cross_s=None if good.all() else float(T.t[~good].iloc[0]),end_fault=int(T.sv_fault.iloc[-1]),trace_sha256=hashlib.sha256((p/'trace.csv').read_bytes()).hexdigest()))
    nominal=None;checkpoint=None
    if all(k in tables for k in PILOT[:2]):nominal=compare(tables[PILOT[0]],tables[PILOT[1]],0,420)
    if PILOT[2] in tables:
        p=folder/PILOT[2];A=pd.read_csv(p/'seed_trace.csv',float_precision='round_trip');B=pd.read_csv(p/'restart_trace.csv',float_precision='round_trip')
        pd.testing.assert_frame_equal(pd.concat([A.iloc[:-1],B],ignore_index=True),tables[PILOT[2]].reset_index(drop=True),check_dtype=False)
        assert A.t.iloc[-1]==B.t.iloc[0]==240
        assert (p/'operating_point.mat').stat().st_size>0
        checkpoint=dict(trajectory=compare(tables[PILOT[1]],tables[PILOT[2]],240,420),seam=compare(A,B,240,240))
    if S.get('anchor_ok') and nominal is not None:assert nominal['ok']
    if S.get('checkpoint_ok'):assert checkpoint and checkpoint['seam']['ok'] and checkpoint['trajectory']['ok']
    pairs=[]
    for d in R[R.group=='tight'].itertuples():
        if d.case_id not in tables or d.parent not in tables:continue
        p=R.set_index('case_id').loc[d.parent]
        pair=dict(case_id=d.case_id,parent=d.parent,classification_match=d.status==p.status,delta_Q_W=abs(d.mean_Qc_W-p.mean_Qc_W),delta_min_SH_K=abs(d.min_SH_K-p.min_SH_K),delta_min_pinchE_K=abs(d.min_pinchE_K-p.min_pinchE_K),delta_initial_inventory_kg=abs(float(tables[d.case_id].cond_mass_kg.iloc[0]+tables[d.case_id].evap_mass_kg.iloc[0]-tables[d.parent].cond_mass_kg.iloc[0]-tables[d.parent].evap_mass_kg.iloc[0])))
        pair['repeatable']=pair['classification_match'] and pair['delta_Q_W']<=20 and pair['delta_min_SH_K']<=.2 and pair['delta_min_pinchE_K']<=.2 and pair['delta_initial_inventory_kg']<=.0002082
        pairs.append(pair)
    pre_ramp={k:compare(tables['nominal_controlled'],v,210,240) for k,v in tables.items() if k not in PILOT[:3]} if 'nominal_controlled' in tables else {}
    return dict(refinement_only=S.get('refinement_only',False),pre_ramp_comparisons=pre_ramp,pilot=S['pilot_only'],expected=len(plan),attempted=len(R),counts=counts,trace_rows=n,nominal_equivalence=nominal,checkpoint=checkpoint,repeat_pairs=pairs,diagnostics=results,complete=len(R)==len(plan) and counts.get('ERROR',0)==0,stored_energy_qualified=False,scope='Exported CSV arithmetic, coupled hot-running quasi-steady continuation; not independent stored-energy reconstruction or physical validation')
if __name__=='__main__':
    a=argparse.ArgumentParser();a.add_argument('folder',type=Path,nargs='?');a.add_argument('--check-plan',action='store_true');args=a.parse_args()
    if args.check_plan:plancheck(pd.read_csv(ROOT/'plan.csv',keep_default_na=False));print('PASS: locked 11-run matrix and paired refinements')
    else:
        if not args.folder:a.error('Provide extracted run directory or --check-plan')
        r=audit(args.folder);s=json.dumps(r,indent=2);(args.folder/'independent_audit.json').write_text(s+'\n');print(s)
