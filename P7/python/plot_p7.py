"""Reproduce the audited factorial screen map from the public full case CSV."""
from pathlib import Path
import pandas as pd
import matplotlib.pyplot as plt
import numpy as np
from matplotlib.colors import ListedColormap
def main():
    root=Path(__file__).resolve().parents[2]
    base=root/'evidence/host/P7'
    primary=pd.read_csv(base/'full/cases.csv').query("group == 'factorial'")
    bounds=['nominal','cold','approach','lowflow']
    cells=['i0_g96','i0_g100','i0_g104','i1_g96','i1_g100','i1_g104']
    fig,ax=plt.subplots(1,3,figsize=(14,4.4),layout='constrained')
    for j,(metric,title) in enumerate([('status','All locked screens'),('min_SH_K','Minimum superheat (K)'),('min_pinchE_K','Minimum evaporator approach proxy (K)')]):
        m=np.array([[primary.set_index('case_id').loc[b+'_'+c,metric] for c in cells] for b in bounds])
        if j==0:
            z=(m=='PASS').astype(int); im=ax[j].imshow(z,cmap=ListedColormap(['#f5c2a8','#a6dbc2']),vmin=0,vmax=1)
        else:
            z=m.astype(float); im=ax[j].imshow(z,cmap='RdYlGn',vmin=-7 if j==2 else -0.5,vmax=7 if j==2 else 5)
            fig.colorbar(im,ax=ax[j],shrink=.72)
        for a in range(4):
            for b in range(6):
                ax[j].text(b,a,('PASS' if z[a,b] else 'FLAG') if j==0 else f'{z[a,b]:.2f}',ha='center',va='center',fontsize=8)
        ax[j].set_xticks(range(6),[c.replace('_','\n') for c in cells],fontsize=9)
        ax[j].set_yticks(range(4),['Nominal','Cold','Approach','Low flow'])
        ax[j].set_title(title,fontsize=11)
    fig.suptitle('P7 | 24 primary hot-running simulations; two tight repeats omitted',fontsize=14)
    fig.savefig(base/'factorial_audit.png',dpi=150)
if __name__=='__main__':main()
