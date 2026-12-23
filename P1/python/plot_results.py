import numpy as np, matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
F=ROOT/'figures';F.mkdir(exist_ok=True)
R=ROOT/'results/python_reference'
for name in ['normal','invalid_sensor','reset','bias']:
 a=np.genfromtxt(R/f'{name}.csv',delimiter=',',names=True);t=a['time_s']/60
 fig,ax=plt.subplots(2,1,figsize=(8,4.7),sharex=True)
 for k,l in [('tank_C','Tank'),('measured_C','Sensor'),('room_C','Room')]:ax[0].plot(t,a[k],label=l)
 ax[0].set_ylabel('Temperature (°C)');ax[0].legend(loc='best',ncol=3,fontsize=8)
 ax[1].step(t,a['compressor'],where='post',label='Compressor');ax[1].step(t,a['fault'],where='post',label='Fault code')
 ax[1].set_xlabel('Minutes');ax[1].set_ylabel('State / fault');ax[1].legend(loc='best',fontsize=8)
 for x in ax:x.grid(alpha=.22)
 fig.suptitle(f'{name.replace("_"," ").title()} — local Python reference (synthetic)')
 fig.tight_layout();fig.savefig(F/f'{name}.png',dpi=180);plt.close(fig)
# architecture diagram
from matplotlib.patches import FancyBboxPatch,FancyArrowPatch
fig,ax=plt.subplots(figsize=(9,4));ax.axis('off');ax.set(xlim=(0,10),ylim=(0,5))
def b(x,y,w,h,t,s,c):
 ax.add_patch(FancyBboxPatch((x,y),w,h,boxstyle='round,pad=.08',fc=c+'20',ec=c,lw=1.5))
 ax.text(x+w/2,y+h*.68,t,ha='center',weight='bold',fontsize=10);ax.text(x+w/2,y+h*.28,s,ha='center',fontsize=8)
def arr(a,b):ax.add_patch(FancyArrowPatch(a,b,arrowstyle='-|>',mutation_scale=12,color='#334155'))
b(.35,3.2,2.7,1.25,'Scenario generator','Independent inputs and faults','#2563eb')
b(3.65,3.2,2.7,1.25,'Controller','Discrete operating logic','#0d9488')
b(6.95,3.2,2.7,1.25,'Thermal plant','L0 → L1 → L2','#dc562b')
arr((3.05,3.8),(3.65,3.8));arr((6.35,3.8),(6.95,3.8))
b(3.65,.85,2.7,1.25,'Verification','Requirements, traces, verdicts','#7c3aed')
arr((8.3,3.2),(8.3,2.65));arr((8.3,2.65),(5.0,2.65));arr((5.0,2.65),(5.0,3.2));arr((5.0,2.65),(5.0,2.1))
ax.text(5,.25,'Only L0 reference executed locally; L1/L2 and commercial tools require MATLAB.',ha='center',fontsize=9)
fig.savefig(F/'architecture.png',dpi=180,bbox_inches='tight');plt.close(fig)
