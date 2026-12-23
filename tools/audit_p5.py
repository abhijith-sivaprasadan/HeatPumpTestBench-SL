"""Independent audit of P5 raw coverage/fault outputs; no MATLAB execution."""
from pathlib import Path
import argparse, io, json, zipfile, re, html
import numpy as np
import pandas as pd
ROOT=Path(__file__).resolve().parents[1]
def audit(path, structural_only=False, native_only=False):
    with zipfile.ZipFile(path) as z:
        prefix=next(n[:-len('summary.json')] for n in z.namelist() if n.endswith('/summary.json') or n=='summary.json')
        def read(n):return z.read(prefix+n)
        def df(n):return pd.read_csv(io.BytesIO(read(n)))
        S=json.loads(read('summary.json'));trace_rows=0
        if not native_only:
            R=df('cases.csv');plan=df('extended_plan.csv')
            baseline=pd.read_csv(ROOT/'P3/3.2a/requirements.csv')
            assert len(R)==165 and len(plan)==112 and list(R.case_id[:53])==list(baseline.case)
            assert list(R.case_id[53:])==list(plan.case_id) and R.case_id.nunique()==165
            assert (R.status=='PASS').all() and (R.mismatch_rows==0).all() and (R.warnings==0).all()
            guard=df('guard_objectives.csv');reg=pd.read_csv(ROOT/'P5/priority_gap_register.csv')
            masked=guard[guard.false_masked.astype(bool)]
            # Recompute reachability from guard expressions represented by signed predicate indices.
            for state, group in guard.groupby('source',sort=False):
                B=np.array([[int(v) for v in f'{i:05b}'] for i in range(32)])
                entered=np.ones(32,dtype=bool)
                seen=[]
                for tid, g in group.groupby('transition_id',sort=False):
                    assert len(set(g.execution_order))==1;seen.append(g.execution_order.iloc[0])
                    p=g.predicate.to_numpy();P=B[:,abs(p)-1].copy();P[:,p<0]=1-P[:,p<0]
                    for k,r in enumerate(g.itertuples(index=False)):
                        test=entered & P[:,:k].all(axis=1)
                        assert int(r.reachable_true)==np.sum(test & (P[:,k]==1))
                        assert int(r.reachable_false)==np.sum(test & (P[:,k]==0))
                    entered &= ~P.all(axis=1)
                assert seen==sorted(set(seen))
            assert set(zip(masked.transition_id,masked.condition_index))==set(zip(reg.transition_id,reg.condition_index)) and len(masked)==14
            C=df('coverage_counts.csv')
            target=np.array([[33,33,44,58,15,29],[7,7,10,10,5,5]]*2)
            assert np.array_equal(C.iloc[:,2:].to_numpy(),target)
            for stage in ['baseline','augmented']:
                text=re.sub(r'\s+',' ',html.unescape(re.sub('<[^>]+>',' ',read(stage+'_coverage.html').decode(errors='replace'))))
                assert '(15/29)' in text and '(44/58)' in text and '(33/33)' in text and '(5/5)' in text
                assert read(stage+'_coverage.cvt')
            # Match every uncovered condition and MC/DC objective directly to the
            # named compound guard in each native HTML report, not only totals.
            report_checks=[]
            for stage in ['baseline','augmented']:
                raw=read(stage+'_coverage.html').decode(errors='replace')
                rows=[re.sub(r'\s+',' ',html.unescape(re.sub('<[^>]+>',' ',r))).strip()
                      for r in re.findall(r'<tr\b.*?</tr>',raw,re.S|re.I)]
                for tid,g in guard.groupby('transition_id',sort=False):
                    if len(g)==1: continue
                    label=g.guard.iloc[0]
                    indices=[i for i,row in enumerate(rows) if row==label]
                    assert len(indices)==1,(stage,label,indices)
                    i=indices[0]; n=len(g)
                    assert rows[i-1]=='Decision/Condition True Out False Out'
                    assert rows[i-n-2]=='Description True False'
                    for k,r in enumerate(g.itertuples(index=False)):
                        cond=rows[i-n-1+k]; mc=rows[i+1+k]
                        name,hit_true,hit_false=cond.rsplit(' ',2)
                        assert mc.startswith(name+' '),(stage,label,cond,mc)
                        missing=bool(r.false_masked)
                        assert int(hit_true)>0 and (int(hit_false)==0)==missing
                        assert ('(' in mc[len(name):])==missing,(stage,label,mc)
                        report_checks.append(dict(stage=stage,transition_id=int(tid),condition_index=k+1,condition=name,true_count=int(hit_true),false_count=int(hit_false),mcdc_missing=missing))
            assert sum(x['mcdc_missing'] for x in report_checks)==28
            truth=df('guard_truth_table.csv')
            assert len(truth)==128
            for state,g in guard.groupby('source',sort=False):
                tab=truth[truth.state==state] if 'state' in truth else truth[truth.source==state]
                B=np.array([[int(v) for v in f'{i:05b}'] for i in range(32)])
                assert np.array_equal(tab[['safe','demand','timer','flow','sh']].to_numpy(),B)
                winner=np.zeros(32,dtype=int)
                for tid,gg in g.groupby('transition_id',sort=False):
                    p=gg.predicate.to_numpy();P=B[:,abs(p)-1].copy();P[:,p<0]=1-P[:,p<0]
                    winner[(winner==0)&P.all(axis=1)]=tid
                assert np.array_equal(tab.winning_transition,winner)
            trace_rows=0
            for n in R.case_id:
                t=df(n+'_trace.csv');trace_rows+=len(t)
                assert np.array_equal(t.t,np.arange(401))
                assert np.array_equal(t[['mode','permit','pump','fault']].to_numpy(),t[['expect_mode','expect_permit','expect_pump','expect_fault']].to_numpy())
                assert np.array_equal(t.permit,t['mode']==2) and np.array_equal(t.pump,t['mode'].isin([1,2,4]))
                if n.startswith('collision_'):
                    m=re.fullmatch(r'collision_(standby|precheck|heating|postrun)_f(1|2|5)_d([01])_lf([01])_ls([01])',n);assert m
                    state,f,d,lf,ls=m.groups();evt={'standby':120,'precheck':150,'heating':180,'postrun':220}[state]
                    assert t.loc[evt,'demand']==int(d) and (t.loc[evt,'flow']<.30)==bool(int(lf)) and (t.loc[evt,'SH']<3)==bool(int(ls))
                    assert (t.loc[evt:,'mode']==3).all() and (t.loc[evt:,'fault']==int(f)).all()
                    assert t.loc[evt-1,'fault']==0
                elif n.startswith('stuck_normal_'):assert (t.loc[180:,'permit']==1).all()
                elif n.startswith('stuck_flagged_'):assert (t.loc[180:189,'permit']==1).all() and (t.loc[190:,'fault']==1).all() and (t.loc[190:,'permit']==0).all()
                elif n=='precheck_low_SH_entry':assert t.loc[150,'permit']==1 and t.loc[151,'fault']==6 and t.loc[151,'permit']==0
            if structural_only:
                assert S['structural_gate']
                return dict(baseline=53,expanded=112,raw_supervisor_mcdc='15/29',priority_masked=14,trace_rows=trace_rows,report_objectives_matched=len(report_checks),truth_table_rows=128,objective_report_checks=report_checks)
        N=df('native_cases.csv');P=df('native_plan.csv');assert len(N)==7 and list(N.case_id)==list(P.case_id)
        sat=pd.read_csv(ROOT/'P3/3.3/reference/saturation.csv');physical=[]
        for d,r in zip(P.itertuples(index=False),N.itertuples(index=False)):
            assert r.completed and r.interface_ok
            t=df(d.case_id+'_native_trace.csv');trace_rows+=len(t);x=t.t.to_numpy()
            assert x[0]==0 and x[-1]==240 and np.all(np.diff(x)>=0)
            tt=np.arange(241);ix=np.searchsorted(x,tt,side='right')-1
            mode=np.where(tt<120,0,np.where(tt<150,1,2));fault=np.zeros_like(tt)
            if d.inject:mode[tt>=180]=3;fault[tt>=180]=d.expected_fault
            elif d.drop:mode[tt>=180]=4;mode[tt>=200]=0
            assert np.array_equal(t.sv_mode.to_numpy()[ix],mode) and np.array_equal(t.sv_fault.to_numpy()[ix],fault)
            assert np.array_equal(t.sv_permit.to_numpy()[ix],mode==2) and np.array_equal(t.sv_pump.to_numpy()[ix],np.isin(mode,[1,2,4]))
            rpm=np.maximum(2700,3000-15*np.maximum(tt-180,0)) if d.inject or d.drop else np.full_like(tt,3000)
            assert np.allclose(t.sv_applied.to_numpy()[ix],rpm,atol=1e-6,rtol=0)
            assert np.max(np.abs(np.interp(tt,x,t.omega)*60/(2*np.pi)-rpm))<=1
            assert np.array_equal(t.sv_valid.to_numpy()[ix],~((d.inject==1)&(tt>=180)))
            assert np.array_equal(t.sv_demand.to_numpy()[ix],~((d.drop==1)&(tt>=180)))
            for code,field,val in [(2,'sv_flow',.299),(3,'fault_Tout',328.15),(4,'fault_SH',2.999),(5,'fault_pressure',1200000)]:
                if d.inject==code:assert np.allclose(t[field].to_numpy()[ix][tt>=180],val,rtol=0,atol=1e-8)
            in_table=t.p1.between(sat.p_Pa.min(),sat.p_Pa.max()).all() and t.p3.between(sat.p_Pa.min(),sat.p_Pa.max()).all()
            sh=t.T1-np.interp(t.p1,sat.p_Pa,sat.T_sat_K);sc=np.interp(t.p3,sat.p_Pa,sat.T_sat_K)-t.T3
            pc=np.minimum(t.T2-t.CTo,t.T3-t.CTi);pe=np.minimum(t.ETi-t.T1,t.ETo-t.T4);mf=t[['m1','m2','m3','m4']].min().min()
            ok=bool(in_table and sh.min()>=3 and sc.min()>0 and pc.min()>0 and pe.min()>0 and mf>0 and r.warnings==0)
            assert ok==bool(r.physical_ok)
            if in_table:assert np.allclose([sh.min(),sc.min(),pc.min(),pe.min(),mf],[r.min_SH_K,r.min_SC_K,r.min_pinchC_K,r.min_pinchE_K,r.min_flow],rtol=1e-7,atol=1e-7)
            physical.append(ok)
        assert physical[0]
        if native_only:
            return dict(native_interface=7,native_physical_pass=sum(physical),trace_rows=trace_rows,scope='MIL only; synthetic signals; no physical shutdown')
        assert S['candidate_P5_gate']
        return dict(baseline=53,expanded=112,raw_supervisor_mcdc='15/29',priority_masked=14,known_blind_spots=4,known_one_tick_exposure=1,native_interface=7,native_physical_pass=sum(physical),trace_rows=trace_rows,scope='MIL only; inspect any physical flags and diagnostics before closure.')
if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('archive',type=Path);p.add_argument('--native-only',action='store_true');p.add_argument('--structural-only',action='store_true');a=p.parse_args();assert not (a.native_only and a.structural_only);print(json.dumps(audit(a.archive,a.structural_only,a.native_only),indent=2))
