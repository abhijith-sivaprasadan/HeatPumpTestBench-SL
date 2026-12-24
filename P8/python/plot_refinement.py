"""Reproduce the P8 residual comparison from the two extracted host archives."""
import argparse
from pathlib import Path
import numpy as np
import pandas as pd
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt

def make(base, refined, out):
    out.mkdir(parents=True, exist_ok=True)
    names=['nominal_fixed','nominal_tol_tight','nominal_step_tight','nominal_both_tight']
    labels=['Original','Tolerance','Step','Both']
    parts=['c_ref','e_ref','c_water','e_water']
    rows=[]; sums=[]; timeline=np.arange(0,421)
    for i,name in enumerate(names):
        cols=['t']+[k+'_'+v for k in parts for v in ['mass','mdot_A','mdot_B']]
        d=pd.read_csv((base if i==0 else refined)/name/'trace.csv',usecols=cols,float_precision='round_trip')
        t=d.t.to_numpy()
        row={'case_id':name,'t_s':timeline}
        for k in parts:
            m=d[k+'_mass'].to_numpy()
            q=(d[k+'_mdot_A']+d[k+'_mdot_B']).to_numpy()
            I=np.r_[0,np.cumsum(np.diff(t)*(q[:-1]+q[1:])/2)]
            r=(m-m[0]-I)*1e6
            row[k+'_residual_mg']=np.interp(timeline,t,r)
            sums.append(dict(case_id=name,volume=k,initial_mass_kg=m[0],change_mg=(m[-1]-m[0])*1e6,integrated_net_flux_mg=I[-1]*1e6,max_abs_residual_mg=np.max(abs(r)),signed_end_residual_mg=r[-1],residual_160s_mg=np.interp(160,t,r),residual_210s_mg=np.interp(210,t,r)))
        rows.append(pd.DataFrame(row))
    df=pd.concat(rows,ignore_index=True); s=pd.DataFrame(sums)
    df.to_csv(out/'mass_diagnostic_1s.csv',index=False,float_format='%.9g')
    s.to_csv(out/'volume_summary.csv',index=False,float_format='%.12g')
    fig,ax=plt.subplots(1,2,figsize=(10,4.2),layout='constrained')
    styles=['-','--','-.',':']
    for k,g in enumerate(parts):
        y=s[s.volume==g].max_abs_residual_mg.to_numpy()
        ax[0].plot(labels,y,marker=['o','s','^','D'][k],label=g.replace('_',' '),linestyle=styles[k])
    ax[0].axhline(1,color='#b23a48',ls='--',label='locked limit')
    ax[0].set_ylabel('Maximum absolute residual (mg)');ax[0].set_title('Four volumes: peak residual');ax[0].legend(fontsize=8);ax[0].grid(alpha=.25)
    for i,name in enumerate(names):
        d=df[df.case_id==name];ax[1].plot(d.t_s,d.e_water_residual_mg,label=labels[i],ls=styles[i])
    ax[1].axhline(1,color='#b23a48',ls='--',label='locked limit');ax[1].axvline(160,color='gray',ls=':',label='speed change onset')
    ax[1].set(xlabel='Time (s)',ylabel='Signed residual (mg)',title='Evaporator water: residual accumulation')
    ax[1].legend(fontsize=8);ax[1].grid(alpha=.25)
    fig.suptitle('P8 nominal numerical refinement — all three repeats FLAGGED')
    fig.savefig(out/'mass_refinement.png',dpi=150)
if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('baseline',type=Path);p.add_argument('refined',type=Path);p.add_argument('output',type=Path)
    a=p.parse_args();make(a.baseline,a.refined,a.output)
