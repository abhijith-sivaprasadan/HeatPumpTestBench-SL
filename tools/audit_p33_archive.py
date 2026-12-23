"""Recompute P3.3 host metrics from the full supplied trace CSVs (NumPy/pandas)."""
import argparse, csv, hashlib, io, json, re, zipfile
from pathlib import Path
import numpy as np
import pandas as pd
ROOT=Path(__file__).resolve().parents[1]
def audit(archive, output=None):
    rows=[]
    with zipfile.ZipFile(archive) as z:
        prefix=next(n.rsplit('/',1)[0] for n in z.namelist() if n.endswith('/summary.json'))
        def read(n):return z.read(prefix+'/'+n)
        plan=pd.read_csv(io.BytesIO(read('plan.csv'))).set_index('case_id')
        cases=pd.read_csv(io.BytesIO(read('cases.csv'))).set_index('case_id')
        summary=json.loads(read('summary.json'))
        console=read('console.txt').decode('utf-8-sig',errors='replace')
        assert not re.search(r'warnings?\s*:|assertion.*triggered|Build/campaign error',console,re.I)
        assert '8/8 standalone assertion groups passed' in console
        assert list(plan.index)==list(cases.index) and len(plan)==6
        sat=pd.read_csv(ROOT/'P3/3.3/reference/saturation.csv')
        for cid,d in plan.iterrows():
            f=pd.read_csv(io.BytesIO(read(cid+'/trace.csv')))
            assert np.isfinite(f.to_numpy()).all()
            t=f.t.to_numpy();assert t[0]==0 and t[-1]==320 and np.all(np.diff(t)>=0)
            q=(f.Cfo-f.Cfi).to_numpy();sh=f.T1-np.interp(f.p1,sat.p_Pa,sat.T_sat_K);sc=np.interp(f.p3,sat.p_Pa,sat.T_sat_K)-f.T3
            assert np.all(f.p1.between(sat.p_Pa.min(),sat.p_Pa.max())) and np.all(f.p3.between(sat.p_Pa.min(),sat.p_Pa.max()))
            pc=np.minimum(f.T2-f.CTo,f.T3-f.CTi);pe=np.minimum(f.ETi-f.T1,f.ETo-f.T4);shaft=f.omega*f.torque
            for name,v in [('Qc',q),('SH',sh),('SC',sc),('pinchC',pc),('pinchE',pe),('shaft',shaft)]:
                assert np.allclose(f[name],v,rtol=1e-8,atol=1e-7), (cid,name)
            def avg(v,a,b):
                tt=np.r_[a,t[(t>a)&(t<b)],b];return np.trapezoid(np.interp(tt,t,v),tt)/(b-a)
            tick=np.arange(321); idx=np.searchsorted(t,tick,side='right')-1;rpm=f.sv_applied.to_numpy()[idx]
            expected=np.where(tick<120,0,np.where(tick<150,1,2))
            digital=bool(np.all(f.sv_mode.to_numpy()[idx]==expected) and np.all(f.sv_fault.to_numpy()[idx]==0) and np.all(f.sv_permit.to_numpy()[idx]==(expected==2)) and np.all(f.sv_pump.to_numpy()[idx]==np.isin(expected,[1,2])) and np.max(np.abs(np.diff(rpm)))<=15+1e-6 and rpm.min()>=2700-1e-6 and rpm.max()<=3000+1e-6 and np.max(np.abs(np.interp(tick,t,f.omega)*60/(2*np.pi)-rpm))<=1 and np.all(rpm[tick<=160]==3000))
            physical=bool(sh.min()>=3 and sc.min()>0 and pc.min()>0 and pe.min()>0 and (f[['m1','m2','m3','m4']]>0).all().all() and pd.isna(cases.loc[cid,'last_warning']))
            y=f.CTo.to_numpy() if d.kind==1 else q
            e1=avg(np.abs(y-d.ref1),215,225);e2=avg(np.abs(y-d.ref2),305,315)
            assert np.allclose(f.app_ref.to_numpy()[idx],np.where(tick<230,d.ref1,d.ref2),atol=1e-8)
            tol=.05 if d.kind==1 else 75
            tracking=bool(abs(rpm[-1]-2700)<=1 and abs(f.app_i.iloc[-1])<=250 and e2>75) if cid=='capacity_unreachable' else bool(d.feedback and e1<=tol and e2<=tol)
            status='PASS' if physical and digital and tracking else ('REFERENCE' if physical and digital and not d.feedback else 'FLAGGED')
            row=dict(case_id=cid,status=status,physical_screen=int(physical),digital_screen=int(digital),tracking_or_saturation_screen=int(tracking),MAE_first=e1,MAE_second=e2,min_SH_K=float(sh.min()),min_SC_K=float(sc.min()),min_pinchC_K=float(pc.min()),min_pinchE_K=float(pe.min()),max_ramp_rpm_s=float(np.max(np.abs(np.diff(rpm)))),min_rpm=float(rpm.min()),max_rpm=float(rpm.max()),end_rpm=float(rpm[-1]),end_integrator_rpm=float(f.app_i.iloc[-1]),mean_Qc_W=avg(q,305,315),shaft_COP=avg(q,305,315)/avg(shaft,305,315),mean_outlet_K=avg(f.CTo,305,315),trace_rows=len(f),min_refrigerant_flow_kg_s=float(f[['m1','m2','m3','m4']].min().min()))
            for k,v in row.items():
                if k in cases.columns:
                    expectedvalue=cases.loc[cid,k]
                    assert (v==expectedvalue if isinstance(v,str) else np.isclose(v,expectedvalue,rtol=1e-7,atol=1e-7)), (cid,k,v,expectedvalue)
            rows.append(row)
            if output:
                cols=['sv_applied','sv_mode','sv_permit','sv_fault','app_ref','app_request','app_i']
                thin=pd.DataFrame({'t_s':tick})
                for k in cols:thin[k]=f[k].to_numpy()[idx]
                for k in ['rpm','Qc','CTo','SH','SC','pinchC','pinchE','shaft']:thin[k]=np.interp(tick,t,f[k])
                thin.to_csv(output/(cid+'_sampled_1s.csv'),index=False,float_format='%.9g')
        a={r['case_id']:r for r in rows}
        e0=np.mean([a['warm_sink_open_loop']['MAE_first'],a['warm_sink_open_loop']['MAE_second']]);e1=np.mean([a['warm_sink_feedback']['MAE_first'],a['warm_sink_feedback']['MAE_second']])
        reduction=1-e1/e0; ds=abs(a['capacity_nominal']['min_SH_K']-a['capacity_refined']['min_SH_K']);dq=abs(a['capacity_nominal']['mean_Qc_W']-a['capacity_refined']['mean_Qc_W'])
        assert sum(r['status']=='PASS' for r in rows)==5 and a['warm_sink_open_loop']['status']=='REFERENCE'
        assert reduction>=.5 and ds<=.2 and dq<=20
        assert np.allclose([reduction,ds,dq],[summary['warm_sink_error_reduction_fraction'],summary['refinement_SH_K'],summary['refinement_capacity_W']],atol=1e-7)
        assert summary['candidate_appliance_gate'] and summary['completed']==6
        report={'cases':6,'passes':5,'references':1,'warning_scan':'no warning/assertion matches in console','warm_sink_error_reduction_fraction':float(reduction),'refinement_SH_K':float(ds),'refinement_capacity_W':float(dq),'min_SH_K_all':min(r['min_SH_K'] for r in rows),'min_SC_K_all':min(r['min_SC_K'] for r in rows),'trace_rows_total':sum(r['trace_rows'] for r in rows),'scope':'Independent recalculation from exported native simulation trace CSVs, not an independent physics simulation or experimental validation.'}
        if output:
            pd.DataFrame(rows).to_csv(output/'independent_metrics.csv',index=False)
            (output/'independent_audit.json').write_text(json.dumps(report,indent=2)+'\n')
        return report
if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('archive',type=Path);p.add_argument('--output',type=Path);a=p.parse_args()
    if a.output:a.output.mkdir(parents=True,exist_ok=True)
    print(json.dumps(audit(a.archive,a.output),indent=2))
