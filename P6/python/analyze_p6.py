"""Post-audit diagnostic extraction and discrete figures (no new simulation).
python analyze_p6.py EXTRACTED_RUN PUBLIC_OUTPUT
"""
from pathlib import Path
import argparse, hashlib, json, re
import numpy as np
import pandas as pd
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from matplotlib.colors import ListedColormap, BoundaryNorm
from matplotlib.patches import Patch

def main(folder,out):
    out.mkdir(parents=True,exist_ok=True)
    derived=out/'derived';derived.mkdir(exist_ok=True)
    figs=out/'derived_figures';figs.mkdir(exist_ok=True)
    r=pd.read_csv(folder/'cases.csv')
    audit=json.loads((folder/'independent_audit.json').read_text())
    assert audit['full_matrix_executed'] and audit['all_pairs_repeatable'] and audit['nominal_anchor_ok']
    assert len(r)==42
    console=(folder/'console.txt').read_text(errors='replace')
    groups=re.split(r'CASE_BEGIN \d+/\d+ (\S+)\s*',console)
    bycase={groups[i]:groups[i+1] for i in range(1,len(groups),2)}
    assert len(bycase)==42
    rows=[]
    for _,d in r.iterrows():
        p=folder/d.case_id/'trace.csv'
        t=pd.read_csv(p,float_precision='round_trip',usecols=['t','SH','SC','pinchC','pinchE','m1','m2','m3','m4','p1','p2','CTo','Cmi','Emi','sv_mode','sv_applied','sv_fault','sv_permit'])
        bad=(t.SH<3)|(t.SC<=0)|(t.pinchC<=0)|(t.pinchE<=0)|(t[['m1','m2','m3','m4']]<=0).any(axis=1)|(t.p1<=0)|(t.p2<=t.p1)|(t.p2>=1200000)|(t.CTo>=328.15)|(t.Cmi<.30)|(t.Emi<=0)
        wc=len(re.findall(r'Warning: At time',bycase[d.case_id]))
        wet=len(re.findall(r'Fluid at port A\s+must\s+be fully vapor|Fluid at port A must\s+be fully vapor',bycase[d.case_id]))
        # Every warning diagnostic in this run is the compressor vapor-state assertion.
        assert wc==wet==d.warnings,(d.case_id,wc,wet,d.warnings)
        kind='PASS'
        if d.status!='PASS':
            assert bad.any()
            if wet:kind='wet-inlet warning'
            elif d.min_SH_K<3:kind='transient low SH'
            elif d.min_pinchE_K<=0:kind='evaporator approach'
            else:kind='other'
        rows.append(dict(case_id=d.case_id,status=d.status,reason=kind,endpoint_physical=int(d.endpoint_physical),first_screen_cross_s=t.t[bad].min() if bad.any() else np.nan,last_screen_cross_s=t.t[bad].max() if bad.any() else np.nan,final_speed_rpm=t.sv_applied.iloc[-1],final_mode=t.sv_mode.iloc[-1],final_fault=t.sv_fault.iloc[-1],warning_count=wc,wet_inlet_warning_count=wet,trace_rows=len(t),source_trace_sha256=hashlib.sha256(p.read_bytes()).hexdigest()))
    diag=pd.DataFrame(rows);diag.to_csv(derived/'diagnostics.csv',index=False)
    assert diag.trace_rows.sum()==audit['trace_rows']
    bad=diag[diag.status=='FLAGGED'];assert (bad.first_screen_cross_s<160).all()
    # Nominal speed sweep, with actual rather than commanded speed.
    plt.rcParams.update({'font.size':10,'axes.spines.top':False,'axes.spines.right':False,'axes.grid':True,'grid.alpha':.22,'savefig.dpi':145})
    n=r[(r.group=='temperature')&(r.sink_delta_K==0)&(r.source_delta_K==0)].sort_values('rpm')
    f,ax=plt.subplots(1,2,figsize=(10,4),layout='constrained')
    for a,y,field,col in zip(ax,[n.mean_Qc_W/1000,n.shaft_COP],['Capacity (kW)','Shaft COP'],['#176d9c','#00857a']):
        a.plot(n.rpm,y,'o-',color=col);a.set(xlabel='Compressor speed (rpm)',ylabel=field,xticks=n.rpm)
        a.set_ylim(min(y)-(max(y)-min(y))*.25,max(y)+(max(y)-min(y))*.25)
        for x,v in zip(n.rpm,y):a.annotate(f'{v:.3f}',(x,v),xytext=(0,8),textcoords='offset points',ha='center')
    f.suptitle('P6 | Nominal water boundaries: capacity versus shaft COP',fontweight='bold')
    f.savefig(figs/'nominal_speed.png');plt.close(f)
    # All speeds have exactly the same pass/fail topology; check reason labels too.
    v=r.merge(diag[['case_id','reason']],on='case_id')
    keys=['PASS','transient low SH','evaporator approach','wet-inlet warning']
    colors=['#148b74','#eab64c','#cb7844','#b83b45']; abbreviations=['PASS','SH','APP','WET']
    f,a=plt.subplots(1,2,figsize=(10,5),layout='constrained')
    for ax,d,xk,yk,xvals,yvals,xt,yt,title in [
       (a[0],v[(v.group=='temperature')&(v.rpm==2850)],'sink_delta_K','source_delta_K',[-2,0,2],[-2,0,2],['28','30','32'],['10','12','14'],'Temperature grid (all 3 speeds)'),
       (a[1],pd.concat([v[v.group=='flow'],v[v.case_id=='T_2850_z_z']]),'cond_flow_factor','evap_flow_factor',[.9,1,1.1],[.9,1,1.1],['90','100','110'],['90','100','110'],'Water-flow grid (2850 rpm)')]:
        M=np.empty((3,3),int)
        for i,y in enumerate(yvals):
            for j,x in enumerate(xvals):
                row=d[(d[xk]==x)&(d[yk]==y)].iloc[0];M[i,j]=keys.index(row.reason)
                if xk=='sink_delta_K':assert (v[(v.group=='temperature')&(v[xk]==x)&(v[yk]==y)].reason==row.reason).all()
        ax.imshow(M,origin='lower',cmap=ListedColormap(colors),norm=BoundaryNorm(np.arange(-.5,4.5),4))
        for i in range(3):
            for j in range(3):ax.text(j,i,abbreviations[M[i,j]],ha='center',va='center',weight='bold',color='white' if M[i,j] in (0,3) else '#252525')
        ax.set(xticks=range(3),xticklabels=xt,yticks=range(3),yticklabels=yt,title=title,xlabel='Sink inlet (°C)' if xk=='sink_delta_K' else 'Condenser flow (%)',ylabel='Source inlet (°C)' if xk=='sink_delta_K' else 'Evaporator flow (%)');ax.grid(False)
    f.legend(handles=[Patch(color=c,label=k) for c,k in zip(colors,keys)],loc='outside lower center',ncol=2,frameon=False)
    f.suptitle('P6 | Discrete feasibility map — no interpolation',weight='bold');f.savefig(figs/'feasibility.png');plt.close(f)
    # Preserve exact raw source rows in initial window of representative cases.
    labels={'T_2850_z_z':'Nominal','T_2850_m2_m2':'Cold source / cool sink','T_2850_z_m2':'Cold source / nominal sink','T_2850_m2_p2':'Warm source / cool sink','F_90_90':'Both flows −10%'}
    f,a=plt.subplots(1,2,figsize=(11,4.6),layout='constrained')
    for cid,label in labels.items():
        t=pd.read_csv(folder/cid/'trace.csv',float_precision='round_trip',usecols=['t','SH','pinchE'])
        t=t[t.t<=12];t.to_csv(derived/(cid+'_initial_12s.csv'),index=False,float_format='%.17g')
        a[0].plot(t.t,t.SH,label=label);a[1].plot(t.t,t.pinchE,label=label)
    a[0].axhline(3,color='#bd3945',ls='--',label='3 K screen');a[1].axhline(0,color='#bd3945',ls='--',label='0 K screen')
    a[0].set(xlabel='Time (s)',ylabel='Suction superheat (K)');a[1].set(xlabel='Time (s)',ylabel='Minimum terminal approach proxy (K)')
    a[1].legend(fontsize=8,loc='best',frameon=False);f.suptitle('P6 | Physical screen crossings during inherited initialization',weight='bold')
    f.savefig(figs/'initialization.png');plt.close(f)
    print(diag.groupby(['reason','endpoint_physical']).size())
if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('folder',type=Path);p.add_argument('out',type=Path);a=p.parse_args();main(a.folder,a.out)
