"""Independent audit of P4 returned host ZIP. No MATLAB execution or model validation."""
import argparse, io, json, zipfile
from pathlib import Path
import numpy as np
import pandas as pd

ROOT=Path(__file__).resolve().parents[1]
def audit(archive):
    req=pd.read_csv(ROOT/'P3/3.2a/requirements.csv')
    plan=pd.read_csv(ROOT/'evidence/host/P3.3/attempt_02/plan.csv')
    native=pd.read_csv(ROOT/'P4/requirements_native.csv')
    expected=[r.requirement+'__'+r.case for r in req.itertuples(index=False)]
    expected += [native.requirement.iloc[k]+'__'+plan.case_id.iloc[k] for k in range(6)]
    assert len(set(expected))==59
    with zipfile.ZipFile(archive) as z:
        matches=[n for n in z.namelist() if n.endswith('/summary.json') or n=='summary.json']
        assert len(matches)==1
        prefix=matches[0][:-len('summary.json')]
        def read(n):return z.read(prefix+n)
        def df(n):return pd.read_csv(io.BytesIO(read(n)))
        def check_files():
            for case in ('Regression','CheckerNegative'):
                for suffix in ('.mldatx','_results.mldatx','_report.zip'):
                    data=read('P4_'+case+suffix)
                    assert zipfile.is_zipfile(io.BytesIO(data)), (case,suffix)
        check_files()
        summary=json.loads(read('summary.json'))
        assert summary['candidate_P4_gate']
        out=df('manager_outcomes.csv')
        assert sorted(out.test_name)==sorted(expected) and (out.outcome=='Passed').all()
        neg=df('negative_outcome.csv')
        assert len(neg)==1 and neg.test_name.iloc[0]=='N01__wrong_permit' and neg.outcome.iloc[0]=='Failed'
        inputs=['demand','reset','valid','flow','Tout','SH','p_high','now_s']
        outputs=['mode','permit','pump','fault']
        rows=0
        for n in expected[:53]+['N01__wrong_permit']:
            tr=df(n+'_trace.csv');m=df(n+'_metrics.csv')
            assert len(m)==1 and m.input_ok.iloc[0] and m.warnings.iloc[0]==0
            assert np.array_equal(tr.t,np.arange(401))
            assert np.array_equal(tr[inputs].to_numpy(),tr[['actual_'+c for c in inputs]].to_numpy())
            delta=np.any(tr[outputs].to_numpy()!=tr[['expect_'+c for c in outputs]].to_numpy(),axis=1)
            if n.startswith('N01'):
                assert np.array_equal(tr.t[delta].to_numpy(),[150])
                diff=tr[outputs].to_numpy()!=tr[['expect_'+c for c in outputs]].to_numpy()
                assert diff.sum()==1 and diff[150,1]
            else: assert not delta.any(),n
            assert int(m.mismatch_rows.iloc[0])==delta.sum()
            rows+=len(tr)
        x=df('classifier_matrix.csv')
        assert len(x)==1250 and x[['valid','flow','Tout','SH','p_high']].drop_duplicates().shape[0]==1250
        invalid=(x.valid!=1)|~np.isfinite(x[['flow','Tout','SH','p_high']]).all(axis=1)
        hot=~invalid&(x.Tout>=328.15);high=~invalid&~hot&(x.p_high>=1200000)
        ref=np.column_stack([invalid.astype(int)+2*hot.astype(int)+5*high.astype(int),x.flow>=.30,x.SH>=3])
        assert np.array_equal(ref,x[['critical','flow_ok','sh_ok']].to_numpy()) and x['pass'].astype(bool).all()
        sat=pd.read_csv(ROOT/'P3/3.3/reference/saturation.csv')
        records=[]
        for i,d in plan.iterrows():
            n=expected[53+i];tr=df(n+'_trace.csv');m=df(n+'_metrics.csv').iloc[0]
            assert m.case_id==d.case_id and m.warnings==0 and m.physical and m.digital and m.assessment
            assert np.isfinite(tr.to_numpy()).all()
            t=tr.t.to_numpy();assert t[0]==0 and t[-1]==320 and np.all(np.diff(t)>=0)
            q=(tr.Cfo-tr.Cfi).to_numpy();sh=tr.T1-np.interp(tr.p1,sat.p_Pa,sat.T_sat_K);sc=np.interp(tr.p3,sat.p_Pa,sat.T_sat_K)-tr.T3
            assert tr.p1.between(sat.p_Pa.min(),sat.p_Pa.max()).all() and tr.p3.between(sat.p_Pa.min(),sat.p_Pa.max()).all()
            pc=np.minimum(tr.T2-tr.CTo,tr.T3-tr.CTi);pe=np.minimum(tr.ETi-tr.T1,tr.ETo-tr.T4)
            assert sh.min()>=3 and sc.min()>0 and pc.min()>0 and pe.min()>0 and (tr[['m1','m2','m3','m4']]>0).all().all()
            for a,b in [('Qc',q),('SH',sh),('SC',sc),('pinchC',pc),('pinchE',pe)]: assert np.allclose(tr[a],b,rtol=1e-8,atol=1e-7)
            tick=np.arange(321);idx=np.searchsorted(t,tick,side='right')-1;rpm=tr.sv_applied.to_numpy()[idx];mode=np.where(tick<120,0,np.where(tick<150,1,2))
            assert np.array_equal(tr.sv_mode.to_numpy()[idx],mode) and np.all(tr.sv_fault.to_numpy()[idx]==0)
            assert np.array_equal(tr.sv_permit.to_numpy()[idx],mode==2) and np.array_equal(tr.sv_pump.to_numpy()[idx],np.isin(mode,[1,2]))
            assert np.max(np.abs(np.diff(rpm)))<=15+1e-6 and np.min(rpm)>=2700-1e-6 and np.max(rpm)<=3000+1e-6 and np.all(rpm[tick<=160]==3000)
            assert np.max(np.abs(np.interp(tick,t,tr.omega)*60/(2*np.pi)-rpm))<=1
            assert np.allclose(tr.app_ref.to_numpy()[idx],np.where(tick<230,d.ref1,d.ref2),rtol=0,atol=1e-8)
            def avg(v,a,b):
                tt=np.r_[a,t[(t>a)&(t<b)],b];return np.trapezoid(np.interp(tt,t,v),tt)/(b-a)
            y=tr.CTo.to_numpy() if d.kind==1 else q
            e1=avg(np.abs(y-d.ref1),215,225);e2=avg(np.abs(y-d.ref2),305,315);Q=avg(q,305,315)
            if d.case_id=='capacity_unreachable':
                assert abs(rpm[-1]-2700)<=1 and abs(tr.app_i.iloc[-1])<=250 and e2>75 and m.assessment_kind=='expected_shortfall'
            elif d.feedback:
                tol=.05 if d.kind==1 else 75
                assert max(e1,e2)<=tol and m.assessment_kind=='tracking'
            else: assert m.assessment_kind=='reference_only'
            assert np.allclose([e1,e2,Q,sh.min(),sc.min(),pc.min(),pe.min()],[m.MAE_first,m.MAE_second,m.mean_Qc_W,m.min_SH_K,m.min_SC_K,m.min_pinchC_K,m.min_pinchE_K],rtol=1e-7,atol=1e-7)
            records.append((e1,e2,Q,sh.min())); rows+=len(tr)
        a=np.array(records);reduction=1-a[3,:2].mean()/a[2,:2].mean();dq=abs(a[5,2]-a[0,2]);ds=abs(a[5,3]-a[0,3])
        assert reduction>=.5 and dq<=20 and ds<=.2
        assert np.allclose([reduction,dq,ds],[summary['warm_sink_error_reduction'],summary['refinement_capacity_W'],summary['refinement_SH_K']],rtol=1e-7,atol=1e-7)
        return {'manager_pass':59,'intentional_failures':1,'classifier_pass':1250,'trace_rows':rows,'warm_sink_reduction':float(reduction),'refinement_capacity_W':float(dq),'refinement_SH_K':float(ds),'scope':'Numerical evidence audit; review embedded Test Manager diagnostics separately.'}

if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('archive',type=Path);args=p.parse_args()
    print(json.dumps(audit(args.archive),indent=2))
