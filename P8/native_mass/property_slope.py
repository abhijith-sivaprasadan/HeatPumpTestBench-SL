"""Diagnostic comparison, not a reconstruction of native internal segment states."""
import argparse,zipfile,xml.etree.ElementTree as ET
from pathlib import Path
import numpy as np,pandas as pd
from scipy.interpolate import RegularGridInterpolator
def matrix(s):
    scale=1e-4 if s.startswith('1e-4') else 1
    return scale*np.array([[float(x) for x in q.split(',')] for q in s[s.index('[')+1:s.index(']')].split(';')])
def compute(folder,source):
    with zipfile.ZipFile(source) as z: root=ET.fromstring(z.read('simulink/systems/system_root.xml'))
    rows=[]
    for v,bname in [('c_water','CWater'),('e_water','EWater')]:
        b=next(b for b in root.findall('Block') if b.get('Name')==bname)
        p={x.get('Name'):x.text for x in b.find('InstanceData').findall('P')}
        assert p['rho_parameterization_2D']=='foundation.enum.rho_parameterization_2D.rho_beta_alpha'
        assert matrix(p['rho_TLU']).shape==matrix(p['rho_TLU_2']).shape
        assert p['T_TLU']=="[273.1600 : 10 : 373.16]'" and p['p_TLU']=='[0.01, 0.1, 5 : 5 : 50]'
        a=matrix(p['alpha_TLU']);T=np.arange(11)*10+273.16;P=np.r_[.01,.1,np.arange(5,51,5)]
        d={q:pd.read_csv(folder/'nominal_both_tight'/f'{v}_{q}.csv',float_precision='round_trip').value.to_numpy() for q in ['T_A','rho_A','p']}
        x=np.mean(d['T_A'][[0,-1]]);pr=np.mean(d['p'][[0,-1]]);r=np.mean(d['rho_A'][[0,-1]])
        slope=(d['rho_A'][-1]-d['rho_A'][0])/(d['T_A'][-1]-d['T_A'][0]);alpha=RegularGridInterpolator((T,P),a)([[x,pr]])[0]
        rows.append(dict(volume=v,mean_endpoint_temperature_K=x,mean_internal_pressure_MPa=pr,observed_port_density_secant_kg_m3_K=slope,linear_alpha_proxy_1_K=alpha,alpha_implied_slope_proxy_kg_m3_K=-r*alpha,ratio=slope/(-r*alpha)))
    return pd.DataFrame(rows)
if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('folder',type=Path);p.add_argument('source',type=Path);p.add_argument('out',type=Path);a=p.parse_args()
    compute(a.folder,a.source).to_csv(a.out,index=False,float_format='%.12g')
