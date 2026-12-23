"""Portable mirror of proposed MATLAB algorithm; independent implementation,
not independent physical validation and not MATLAB/Simulink execution."""
import numpy as np
from pathlib import Path
import csv, json
ROOT=Path(__file__).resolve().parents[1]
P=np.array([1,418000,3e6,8,180,360,8000,3.5,60,90,120,60,30,.3,55,20,.383,1])
NAMES=['normal','no_demand','invalid_sensor','low_flow','startup_no_flow','overtemp','reset','cycling','bias','stuck','cold']
COLS='time_s tank_C room_C measured_C mode fault compressor pump flow_kg_s heat_W elec_W emitter_W tank_loss_W building_loss_W balance_W off_s'.split()
def scenario(name,dt=1):
 t=np.arange(0,900+dt/2,dt)
 U=np.tile([7.,35,1,1,0,1,0,1,1,0],(len(t),1))
 x=np.array([30.,19,0,0,300,0])
 if name=='no_demand':U[:,2]=0
 elif name=='invalid_sensor':U[t>=300,5]=0
 elif name=='low_flow':U[t>=300,3]=0
 elif name=='startup_no_flow':U[:,3]=0
 elif name=='overtemp':x[0]=56
 elif name=='bias':U[t>=300,4]=8
 elif name=='stuck':U[t>=300,9]=1
 elif name=='reset':
  U[(t>=200)&(t<400),5]=0;U[(t>=420)&(t<430),6]=1
 elif name=='cycling':U[:,1]=32+4*((t//40)%2)
 elif name=='cold':U[:,0]=-7
 elif name!='normal':raise ValueError(name)
 return t,U,x
def step(x,u,p=P):
 dt,Cw,Cr,Uw,Ur,Ue,Qnom,COP,pumpw,fanw,offmin,onmin,pre,flowmin,Tlim,post,flow_nom,db=p
 T,R,mode,age,off,fault=x
 meas=30. if u[9]>.5 else T+u[4]
 want=u[2]>.5 and meas<u[1]-db
 satisfied=u[2]<.5 or meas>=u[1]+db
 bad=u[5]<.5 or not np.isfinite(meas) or meas< -10 or meas>85
 trip=1 if bad else 2 if T>=Tlim or meas>=Tlim else 3 if ((mode==2 or (mode==1 and age>=pre)) and u[3]<flowmin) else 0
 nxt=mode
 if trip:nxt=3;fault=trip
 elif mode==3:
  if u[6]>.5 and T<Tlim-2 and meas<Tlim-2 and u[3]>=flowmin and not bad:nxt=0;fault=0
 elif mode==0:
  if want and off>=offmin:nxt=1
 elif mode==1:
  if satisfied:nxt=0
  elif age>=pre and u[3]>=flowmin:nxt=2
 elif mode==2:
  if satisfied and age>=onmin:nxt=4
 elif mode==4:
  if age>=post:nxt=0
 cmd=float(nxt==2);pump=float(nxt in (1,2,4));flow=flow_nom*pump*max(0,u[3])
 cap=Qnom*np.clip(1+.025*(u[0]-7),.35,1.25)*max(0,u[8]);cop=np.clip(COP+.065*(u[0]-7)-.055*(T-35),1.2,6)
 Q=cmd*cap*np.clip(u[3],0,1);Pel=Q/cop+pumpw*pump+fanw*cmd
 emit=Ue*max(T-R,0)*min(1,flow/flow_nom);loss=Uw*(T-20);load=Ur*max(0,u[7])*(R-u[0])
 Tn=T+dt*(Q-emit-loss)/Cw;Rn=R+dt*(emit-load)/Cr
 res=(Cw*(Tn-T)+Cr*(Rn-R))/dt-(Q-loss-load)
 offn=0 if cmd else off+dt
 return np.array([Tn,Rn,nxt,age+dt if nxt==mode else dt,offn,fault]),np.array([T,R,meas,nxt,fault,cmd,pump,flow,Q,Pel,emit,loss,load,res,offn])
def simulate(U,x,p=P):
 rows=[]
 for u in U:
  x,y=step(x,u,p);rows.append(y)
 return np.array(rows)
def assess(name,t,y):
 c=y[:,5]>0;f=y[:,4]
 if not np.all(np.isfinite(y)) or np.max(abs(y[:,13]))>1e-5 or np.any(y[:,7]<0) or np.any(y[:,9]<0) or np.any(c & ((y[:,7]<P[16]*P[13])|(f>0))):return 'FAIL','invariant'
 if name=='normal':ok=np.any(c[t>30]) and not np.any(f)
 elif name=='no_demand':ok=not np.any(c)
 elif name=='invalid_sensor':ok=np.any(c[t<300]) and not np.any(c[t>=300]) and np.all(f[t>=300]==1)
 elif name=='low_flow':ok=np.any(c[t<300]) and not np.any(c[t>=300]) and np.all(f[t>=300]==3)
 elif name=='startup_no_flow':ok=not np.any(c) and np.any(f[t>=30]==3)
 elif name=='overtemp':ok=not np.any(c) and np.all(f==2)
 elif name=='reset':ok=np.any(c[t<200]) and not np.any(c[(t>=200)&(t<420)]) and np.all(f[(t>=200)&(t<420)]==1) and np.any(c[t>450])
 elif name=='cycling':
  edges=np.diff(np.r_[False,c].astype(int));starts=t[edges==1];stops=t[edges==-1]
  ok=len(starts)>=2 and all(len(stops[stops<s])>0 and s-max(stops[stops<s])>=P[10] for s in starts[1:])
 else:return 'OBSERVED','exploratory; no detection claim'
 return ('PASS' if ok else 'FAIL'),'directed temporal predicate'
def main():
 output=ROOT/'results'/'python_reference';output.mkdir(parents=True,exist_ok=True)
 rows=[]
 for name in NAMES:
  t,U,x=scenario(name);Y=simulate(U,x);status,notes=assess(name,t,Y)
  np.savetxt(output/f'{name}.csv',np.c_[t,Y],delimiter=',',header=','.join(COLS),comments='')
  rows.append(dict(case_id=name,status=status,notes=notes,max_balance_W=float(max(abs(Y[:,13]))),energy_kWh=float(np.sum(Y[:-1,9])*P[0]/3600000)))
 # independent pure-water analytic reference (not a plant trajectory claim)
 dt=1;N=600;mass=100;cp=4180;W=8000
 # configure off-state? use independent explicit energy integration, pure tank
 T=30.
 for k in range(N):T+=dt*W/(mass*cp)
 expected=30+W*N/(mass*cp)
 assert abs(T-expected)<1e-10
 result={'scope':'Python implementation and temporal predicates; not MATLAB, SLX, hardware or field validation','cases':rows,'analytical_isolated_tank_C':expected,'euler_tank_C':T,'max_analytical_error_C':abs(T-expected)}
 (output/'summary.json').write_text(json.dumps(result,indent=2))
 with (output/'summary.csv').open('w',newline='') as f:
  w=csv.DictWriter(f,fieldnames=rows[0]);w.writeheader();w.writerows(rows)
 print(json.dumps(result,indent=2))
 assert not any(r['status']=='FAIL' for r in rows)
if __name__=='__main__':main()
