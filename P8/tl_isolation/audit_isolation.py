"""Diagnostic, not full appliance qualification."""
import argparse,json,sys
from pathlib import Path
import numpy as np,pandas as pd
ROOT=Path(__file__).resolve().parent
sys.path.insert(0,str(ROOT if (ROOT/'audit_native.py').is_file() else ROOT.parent/'native_mass'))
from audit_native import native,balance
def audit(folder):
    expected=pd.read_csv(ROOT/'plan.csv');actual=pd.read_csv(folder/'plan.csv');pd.testing.assert_frame_equal(expected,actual)
    s=json.loads((folder/'summary.json').read_text());assert s['source_sha256']=='4d6f2f11d03d476615decf29bbc5d917401fd644b9a2cf8294fe400c9dcedeb5'
    c=pd.read_csv(folder/'cases.csv');assert list(c.case_id)==list(expected.case_id)
    rows=[]
    for d in c.itertuples():
        p=folder/d.case_id
        if d.status!='COMPLETED':
            rows.append(dict(case_id=d.case_id,status=d.status));continue
        cfg=json.loads((p/'contract.json').read_text());assert cfg['mode'].endswith(d.enum_suffix) and cfg['water_inlet_K']==284.15
        def read(k,sign=1):
            t=pd.read_csv(p/f'{k}.csv',float_precision='round_trip');assert t.t_s.iloc[0]==0 and t.t_s.iloc[-1]==120
            return native(t.t_s,sign*t.value)
        m=read('mass');a=read('mdot_A');b=read('mdot_B')
        n,nt=balance(m,a,b)
        e,et=balance(m,read('w_m_in'),read('w_m_out',-1))
        ti=read('w_T_in');to=read('w_T_out')
        rows.append(dict(case_id=d.case_id,status=d.status,native_peak_mg=n['event_peak_kg']*1e6,sensor_peak_mg=e['event_peak_kg']*1e6,native_end_mg=n['event_end_kg']*1e6,sensor_end_mg=e['event_end_kg']*1e6,native_pass=n['event_candidate_pass'],sensor_pass=e['event_candidate_pass'],inlet_final_K=float(ti[2][-1]),outlet_change_K=float(to[2][-1]-to[2][0]),warnings=int(d.warnings)))
        nt.to_csv(p/'native_residual.csv',index=False);et.to_csv(p/'sensor_residual.csv',index=False)
    return dict(results=rows,complete=s['completed']==4,full_p8_qualified=False)
if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('folder',type=Path);a=p.parse_args();d=audit(a.folder);(a.folder/'isolation_audit.json').write_text(json.dumps(d,indent=2)+'\n');print(json.dumps(d,indent=2))
