"""Exploratory 60-case L0 envelope: 5 ambient, 3 setpoints, 4 building heat-loss multipliers.
Synthetic scenarios; not a validated equipment map or pass/fail qualification."""
import csv,itertools
import numpy as np
from reference import P,ROOT,scenario,simulate
out=ROOT/'results'/'python_reference'/'envelope.csv'
rows=[]
for ambient,setpoint,loadfactor in itertools.product([-15,-7,2,7,12],[35,45,55],[.25,.5,.75,1]):
 t,U,x=scenario('normal');U[:,0]=ambient;U[:,1]=setpoint;U[:,7]=loadfactor
 Y=simulate(U,x); dt=P[0]; heat=np.sum(Y[:-1,8])*dt/3600000;elec=np.sum(Y[:-1,9])*dt/3600000
 rows.append(dict(ambient_C=ambient,setpoint_C=setpoint,building_loss_multiplier=loadfactor,
  status='OBSERVED_SYNTHETIC',heating_kWh=heat,electric_kWh=elec,interval_COP=heat/elec if elec>0 else '',
  final_tank_C=Y[-1,0],final_room_C=Y[-1,1],max_fault_code=int(max(Y[:,4])),
  starts=int(np.sum(np.diff(np.r_[False,Y[:,5]>0].astype(int))==1))))
with out.open('w',newline='') as f:
 w=csv.DictWriter(f,fieldnames=rows[0]);w.writeheader();w.writerows(rows)
print('Wrote',len(rows),'exploratory combinations. Short 900 s transients, not steady or seasonal performance.')
