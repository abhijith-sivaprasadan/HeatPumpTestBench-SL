"""Reproduce the alternate quadrature diagnostic from frozen merged traces."""
import argparse
from pathlib import Path
import numpy as np
import pandas as pd
from scipy.interpolate import PchipInterpolator
def compare(base,ref):
    rows=[]
    for c in ('nominal_fixed','nominal_tol_tight','nominal_step_tight','nominal_both_tight'):
        f=(base if c=='nominal_fixed' else ref)/c/'trace.csv'
        for v in ('c_water','e_water'):
            d=pd.read_csv(f,usecols=['t',v+'_mass',v+'_mdot_A',v+'_mdot_B'],float_precision='round_trip')
            t=d.t.to_numpy();m=d[v+'_mass'].to_numpy();q=(d[v+'_mdot_A']+d[v+'_mdot_B']).to_numpy();assert np.all(np.diff(t)>0)
            a=np.r_[0,np.cumsum(np.diff(t)*(q[:-1]+q[1:])/2)]
            b=PchipInterpolator(t,q).antiderivative()(t)
            rows.append(dict(case_id=c,volume=v,trap_peak_mg=np.max(abs(m-m[0]-a))*1e6,pchip_peak_mg=np.max(abs(m-m[0]-b))*1e6,integral_end_difference_mg=(a[-1]-b[-1])*1e6))
    return pd.DataFrame(rows)
if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('baseline',type=Path);p.add_argument('refined',type=Path);p.add_argument('out',type=Path);a=p.parse_args()
    compare(a.baseline,a.refined).to_csv(a.out,index=False,float_format='%.12g')
