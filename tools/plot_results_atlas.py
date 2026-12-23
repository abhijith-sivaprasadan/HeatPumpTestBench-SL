"""Generate the evidence-only P1–P5 results atlas. No simulated or fitted points added."""
from pathlib import Path
import numpy as np
import pandas as pd
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from matplotlib.ticker import EngFormatter, NullFormatter
from matplotlib.colors import ListedColormap
R=Path(__file__).resolve().parents[1]; O=R/'docs/figures';O.mkdir(exist_ok=True)
BLUE='#22679a'; TEAL='#00857a'; RED='#c44737'; ORANGE='#c78a27'; GRAY='#778493'; NAVY='#18364c'
plt.rcParams.update({'font.family':'DejaVu Sans','font.size':10,'axes.titlesize':11,'axes.labelsize':10,'axes.spines.top':False,'axes.spines.right':False,'axes.grid':True,'grid.alpha':.22,'axes.axisbelow':True,'figure.facecolor':'white','axes.facecolor':'white','text.color':NAVY,'axes.labelcolor':NAVY,'xtick.color':NAVY,'ytick.color':NAVY,'legend.frameon':False,'savefig.dpi':135})
def read(p,**kw):return pd.read_csv(R/p,**kw)
def fig(title,subtitle,n=1,m=1,size=(10,5)):
 f,a=plt.subplots(n,m,figsize=size,layout='constrained',squeeze=False)
 f.suptitle(title+'\n'+subtitle,fontsize=12,fontweight='bold',color=NAVY)
 return f,a.ravel()
def save(f,name):f.savefig(O/(name+'.png'),dpi=135);plt.close(f)
def mark(ax,x,y,**kw):ax.plot(x,y,'o-',markersize=4,**kw)
def nice(s):return str(s).replace('_',' ')
# 01
f,a=fig('P1 | Reduced-order thermal response','Host Simulink traces • normal operation and sensor-invalid case',2,2,(10,6.2))
cols='time_s tank_C room_C measured_C mode fault compressor pump flow_kg_s heat_W elec_W emitter_W tank_loss_W building_loss_W balance_W off_s'.split()
for j,case in enumerate(['normal','invalid_sensor']):
 d=read('P1/evidence/p1/'+case+'_simulink.csv',header=None,names=cols)
 a[j].plot(d.time_s,d.tank_C,label='Tank',color=BLUE);a[j].plot(d.time_s,d.room_C,label='Room',color=TEAL);a[j].set(title=nice(case).title(),ylabel='Temperature (°C)');a[j].legend()
 a[j+2].plot(d.time_s,d.heat_W/1000,color=BLUE,label='Heating');a[j+2].plot(d.time_s,d.elec_W/1000,color=ORANGE,label='Electrical');a[j+2].set(xlabel='Time (s)',ylabel='Power (kW)');a[j+2].legend()
 if j==1:
  for ax in [a[j],a[j+2]]:ax.axvline(300,color=RED,ls='--',label='Invalid at 300 s');ax.legend()
save(f,'01_p1_thermal_response')
# 02
d=read('P1/evidence/p1/continuum.csv');f,a=fig('P1 | Temporal convergence','Constant-heating analytical continuum reference • not switched-mode convergence',1,2,(10,4.2))
a[0].loglog(d.dt_s,d.max_error_K,'o-',color=BLUE,label='Host endpoint error');a[0].loglog(d.dt_s,d.max_error_K.iloc[0]*d.dt_s/d.dt_s.iloc[0],'--',color=GRAY,label='First-order reference');a[0].set(xlabel='Time step (s)',ylabel='Max endpoint error (K)');a[0].legend()
a[1].plot(d.dt_s,d.observed_order,'o-',color=TEAL);a[1].axhline(1,color=GRAY,ls='--');a[1].set(xscale='log',xlabel='Time step (s)',ylabel='Observed order',ylim=(.985,1.015));save(f,'02_p1_convergence')
# 03
d=read('P2/2.1/results/nominal_states.csv');f,a=fig('P2.1 | Nominal idealized refrigerant cycle','Four exported R134a state points • straight connectors are schematic, not process paths',1,2,(10,4.5))
i=[0,1,2,3,0]
for ax,x,y,xlab,ylab in [(a[0],d.h_J_kg/1000,d.p_Pa/1e6,'Enthalpy (kJ/kg)','Pressure (MPa)'),(a[1],d.s_J_kgK/1000,d.T_C,'Entropy (kJ/kg·K)','Temperature (°C)')]:
 ax.plot(x.iloc[i],y.iloc[i],'-o',color=BLUE)
 for j in range(4):ax.annotate(str(j+1),(x.iloc[j],y.iloc[j]),xytext=(7,5),textcoords='offset points',fontweight='bold')
 ax.set(xlabel=xlab,ylabel=ylab)
a[0].set_yscale('log');save(f,'03_p2_cycle_state_diagrams')
# 04
d=read('P2/2.1/results/envelope.csv');d=d[d.eta_is==.7];f,a=fig('P2.1 | Idealized heating COP sensitivity','Prescribed 8 kW duty, ηis = 0.70, 150 W auxiliary load • virtual sensitivities only',1,3,(12,4.5));vmin=d.COP_with_aux.min();vmax=d.COP_with_aux.max()
for ax,fluid in zip(a,['R134a','R290','R32']):
 t=d[d.fluid==fluid].pivot(index='supply_C',columns='ambient_C',values='COP_with_aux').sort_index();im=ax.imshow(t,origin='lower',aspect='auto',vmin=vmin,vmax=vmax,cmap='viridis')
 ax.set(xticks=range(len(t.columns)),xticklabels=t.columns,yticks=range(len(t.index)),yticklabels=t.index,title=fluid,xlabel='Ambient (°C)',ylabel='Supply (°C)')
 for i in range(len(t.index)):
  for j in range(len(t.columns)):
   z=t.iloc[i,j];ax.text(j,i,f'{z:.2f}',ha='center',va='center',color='white' if (z-vmin)/(vmax-vmin)<.55 else 'black',fontsize=8)
 ax.grid(False)
f.colorbar(im,ax=a.tolist(),label='COP with assumed auxiliary power',shrink=.75);save(f,'04_p2_cop_envelope')
# 05
d=read('evidence/derived/compressor_sensitivity.csv');r=read('P2/2.2/reference/native_target_cases.csv');q=d[d.stage=='refinement'].merge(r[['case_id','T_in_K','T_out_K']],on='case_id',validate='many_to_one');q['suction_err']=abs(q.T_in-q.T_in_K);q['discharge_err']=abs(q.T_out-q.T_out_K)
f,a=fig('P2.2 | Compressor numerical sensitivity','Nine positive-flow cases at each smoothing level • original limits retained',1,2,(10,4.5))
for ax,key,title in [(a[0],'suction_err','Suction temperature'),(a[1],'discharge_err','Discharge temperature')]:
 for cid,g in q.groupby('case_id'):
  ax.loglog(g.q_rev,g[key],'-o',color=GRAY,alpha=.4,markersize=3)
 g=q.groupby('q_rev')[key].max();ax.loglog(g.index,g.values,'o-',color=RED,lw=2.2,label='Worst of nine');ax.invert_xaxis();ax.set(title=title,xlabel='Reversal smoothing (Pa)',ylabel='Absolute error (K)');ax.legend()
save(f,'05_p2_compressor_refinement')
# 06
d=read('P2/2.3e/evidence/python_rating.csv');w=read('P2/2.3e/reference/water_flow_sweep.csv');f,a=fig('P2.3 | Separate fixed-pressure heat exchanger rating','34-case Python rating and archived reference sweep • not native HX validation',1,2,(10,4.5))
for hx,color in [('condenser',RED),('evaporator',BLUE)]:
 p=d[d.name==hx].pivot(index='case_id',columns='resolution',values='Q_W')
 x=[100,400];y=[100*abs(p[i]/p[1600]-1).max() for i in x]
 a[0].loglog(x,y,'o-',label=hx,color=color);g=w[(w.name==hx)&(w.reference_status=='SOLVED')]
 if len(g):a[1].plot(g.water_scale,g.pinch_K,'o-',label=hx,color=color)
a[0].axhline(.05,color=GRAY,ls='--',label='Fine/medium gate');a[0].set(xlabel='Property resolution',ylabel='Worst duty deviation vs 1600 (%)');a[0].legend()
a[1].axhline(.5,color=GRAY,ls='--',label='Approach screen');a[1].set(xlabel='Water-flow multiplier',ylabel='Minimum local approach (K)');a[1].legend();save(f,'06_p2_hx_rating')
# 07
d=read('P2/2.5a/evidence/P24C/qualification.csv');f,a=fig('P2.4 | Native expansion restriction agreement','22 forward-flow runs • Bernoulli and enthalpy-conservation checks',1,2,(10,4.5))
a[0].scatter(d.Bernoulli_reference*1000,d.mdot_in*1000,c=TEAL,s=35);lim=[min(d.Bernoulli_reference.min(),d.mdot_in.min())*1000,max(d.Bernoulli_reference.max(),d.mdot_in.max())*1000];a[0].plot(lim,lim,'--',c=GRAY);a[0].set(xlabel='Bernoulli reference (g/s)',ylabel='Native mass flow (g/s)')
a[1].scatter(d.pressure_ratio,d.flow_error_pct,c=BLUE,s=35);a[1].axhline(0,c=GRAY,ls='--');a[1].set(xlabel='Downstream/upstream pressure ratio',ylabel='Signed flow error (%)');save(f,'07_p2_valve_reference')
# 08
d=read('P2/2.6b/audit/storage_audit.csv');f,a=fig('P2.6 | Modeled refrigerant mass consistency','Native HX inventory redistribution vs integrated-port mismatch • no measured charge',1,2,(10,4.5));x=np.arange(len(d))
a[0].bar(x-.18,d.cond_max_delta_kg*1000,.36,color=RED,label='Condenser');a[0].bar(x+.18,d.evap_max_delta_kg*1000,.36,color=BLUE,label='Evaporator');a[0].set(ylabel='Peak redistribution (g)',xticks=x,xticklabels=d.case_id);a[0].legend()
a[1].bar(x-.18,d.cond_mass_residual_max_kg*1e9,.36,color=RED,label='Condenser');a[1].bar(x+.18,d.evap_mass_residual_max_kg*1e9,.36,color=BLUE,label='Evaporator');a[1].set(ylabel='Max mass residual (µg)',xticks=x,xticklabels=d.case_id);a[1].legend()
for ax in a:ax.tick_params(axis='x',rotation=25)
save(f,'08_p2_mass_consistency')
# 09
d=read('evidence/host/P3.1/cases.csv');f,a=fig('P3.1 | Superheat feedback under valve gain loss','Feedforward-only vs PI feedback • all six simulation cases',1,2,(10,5));labels=[nice(v).replace('feedback','FB').replace('gain loss','gain loss\n') for v in d.case_id];c=[TEAL if v else RED for v in d.control_screen]
a[0].scatter(d.hold_MAE_K,labels,c=c,s=55,zorder=3);a[0].set(xlabel='Hold-window MAE (K)',xscale='log');a[0].invert_yaxis()
a[1].barh(labels,d.SH_min_K,color=c);a[1].axvline(3,c=RED,ls='--',label='3 K screen');a[1].set(xlabel='Minimum suction superheat (K)');a[1].invert_yaxis();a[1].legend();save(f,'09_p3_superheat_feedback')
# 10
d=read('evidence/host/P3.2d/cases.csv');f,a=fig('P3.2d | Boundary sensitivity exposes weak cases','Minimum active superheat • red = flagged, green = passed scoped screen',1,1,(10,5));labels=[nice(v) for v in d.case_id];c=[TEAL if v=='PASS' else RED for v in d.status]
a[0].barh(labels,d.min_active_SH_K,color=c);a[0].axvline(3,color=RED,ls='--',label='3 K screen');a[0].axvline(0,color=GRAY);a[0].set(xlabel='Minimum active suction superheat (K)',xlim=(-.5,6));a[0].invert_yaxis();a[0].legend()
for i,v in enumerate(d.min_active_SH_K):a[0].text(max(v,0)+.07,i,f'{v:.3f}',va='center',fontsize=9)
save(f,'10_p3_boundary_flags')
# 11
f,a=fig('P4 | Closed-loop capacity control under warmer sink','Actual 1 s sampled host exports • open-loop comparator vs feedback',2,1,(10,6.4))
for name,color,label in [('A03__warm_sink_open_loop',ORANGE,'Open-loop comparator'),('A03__warm_sink_feedback',BLUE,'Feedback')]:
 d=read('evidence/host/P4/'+name+'_sampled_1s.csv');d=d[d.sample_time_s>=150]
 a[0].plot(d.sample_time_s,d.Qc/1000,label=label,c=color);a[1].plot(d.sample_time_s,d.sv_applied,label=label,c=color)
a[0].plot(d.sample_time_s,d.app_ref/1000,'--',c=GRAY,label='Reference');a[0].set(ylabel='Condenser heat (kW)');a[0].legend(ncol=3);a[1].set(xlabel='Time (s)',ylabel='Applied speed (rpm)');a[1].legend();save(f,'11_p4_capacity_comparator')
# 12
f,a=fig('P4 | Temperature tracking and saturation','Executed 1 s samples • reachable temperature and unreachable capacity references',2,2,(10,6.5))
d=read('evidence/host/P4/A02__temperature_nominal_sampled_1s.csv');d=d[d.sample_time_s>=150]
a[0].plot(d.sample_time_s,d.CTo,label='Outlet',color=BLUE);a[0].plot(d.sample_time_s,d.app_ref,'--',c=GRAY,label='Reference');a[0].set(ylabel='Outlet (K)',title='Temperature control');a[0].legend()
a[2].plot(d.sample_time_s,d.sv_applied,c=BLUE);a[2].set(xlabel='Time (s)',ylabel='Speed (rpm)')
d=read('evidence/host/P4/A04__capacity_unreachable_sampled_1s.csv');d=d[d.sample_time_s>=150]
a[1].plot(d.sample_time_s,d.Qc/1000,label='Heat',c=BLUE);a[1].plot(d.sample_time_s,d.app_ref/1000,'--',c=GRAY,label='Reference');a[1].set(ylabel='Condenser heat (kW)',title='Unreachable capacity');a[1].legend();a[3].plot(d.sample_time_s,d.sv_applied,c=BLUE);a[3].axhline(2700,c=RED,ls='--',label='Minimum speed');a[3].set(xlabel='Time (s)',ylabel='Speed (rpm)');a[3].legend();save(f,'12_p4_temperature_saturation')
# 13
f,a=fig('P5 | Native low-flow signal injection','Sensor override at 180 s • unchanged physical boundaries • positive-speed derate',3,1,(10,7))
for case,color,label in [('nominal_reference',GRAY,'No fault'),('low_flow_signal',BLUE,'Low-flow signal')]:
 d=read('evidence/derived/'+case+'_native_sampled_1s.csv');d=d[d.sample_time_s>=150]
 a[0].step(d.sample_time_s,d.sv_permit,where='post',c=color,label=label);a[1].plot(d.sample_time_s,d.rpm,c=color,label=label);a[2].plot(d.sample_time_s,d.SH,c=color,label=label)
for ax in a:ax.axvline(180,c=RED,ls='--');ax.legend(loc='best')
a[0].set(ylabel='Heating permit',yticks=[0,1]);a[1].set(ylabel='Compressor rpm');a[2].axhline(3,c=ORANGE,ls=':',label='3 K screen');a[2].set(ylabel='Actual superheat (K)',xlabel='Time (s)');save(f,'13_p5_native_fault_response')
# 14
f,a=fig('P5 | Reproduced supervisory limitations','Expected-behavior characterizations, not safety passes',2,2,(10,6.4))
d=read('evidence/host/P5/attempt_02/precheck_low_SH_entry_trace.csv');d=d[d.t.between(145,155)]
a[0].step(d.t,d.SH,where='post',c=BLUE);a[0].axhline(3,c=RED,ls='--');a[0].set(title='Low superheat before precheck expiry',ylabel='Reported SH (K)')
a[2].step(d.t,d.permit,where='post',c=RED,label='Permit');a[2].set(xlabel='Time (s)',ylabel='Permit',yticks=[0,1]);a[2].annotate('One tick',xy=(150.5,1),xytext=(152,.6),arrowprops={'arrowstyle':'->','color':RED})
for name,color,label in [('stuck_normal_flow',RED,'Stuck normal'),('stuck_flagged_flow',BLUE,'External invalid flag')]:
 d=read('evidence/host/P5/attempt_02/'+name+'_trace.csv');d=d[d.t.between(175,200)]
 if name=='stuck_normal_flow':
  a[1].step(d.t,d.true_flow,where='post',c=RED,label='Synthetic true flow');a[1].step(d.t,d.flow,where='post',c=GRAY,label='Reported flow')
 a[3].step(d.t,d.permit,where='post',c=color,label=label)
a[1].axhline(.3,c=ORANGE,ls=':');a[1].set(title='Stuck-normal flow',ylabel='Flow (kg/s)');a[1].legend();a[3].set(xlabel='Time (s)',ylabel='Permit',yticks=[0,1]);a[3].legend();save(f,'14_p5_known_limitations')
# 15
d=read('evidence/host/P5/attempt_02/coverage_counts.csv');d=d[d.stage=='augmented'];f,a=fig('P5 | Structural coverage — raw denominators','Baseline and augmented totals identical • no objective exclusions',1,2,(10,4.2))
for ax,(_,r) in zip(a,d.iterrows()):
 labels=['Decision','Condition','MC/DC'];hit=np.array([r.decision_hit,r.condition_hit,r.mcdc_hit]);total=np.array([r.decision_total,r.condition_total,r.mcdc_total]);v=100*hit/total
 ax.barh(labels,v,color=TEAL,label='Hit');ax.barh(labels,100-v,left=v,color='#dce2e7',label='Uncovered')
 for i,(h,t,p) in enumerate(zip(hit,total,v)):ax.text(min(p/2,50),i,f'{h}/{t}',ha='center',va='center',color='white',fontweight='bold')
 ax.set(xlim=(0,100),xlabel='Coverage (%)',title=r.component);ax.invert_yaxis()
a[1].legend(loc='lower center',bbox_to_anchor=(.5,-.35),ncol=2);save(f,'15_p5_coverage')
print(f'Generated {len(list(O.glob("*.png")))} figures')
