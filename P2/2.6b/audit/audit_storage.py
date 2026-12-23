"""Reproduce the audited internal-vs-port mass and energy-flow checks."""
import csv
from pathlib import Path
import numpy as np
ROOT=Path(__file__).resolve().parents[1]
def run(d):
    p=np.genfromtxt(d/'port_traces.csv',delimiter=',',names=True)
    a=np.genfromtxt(d/'internal_traces.csv',delimiter=',',names=True)
    rows=list(csv.DictReader((d/'log_inventory.csv').open()))
    m={r['path']:r for r in rows}
    def f(k,unit):
        r=m[k];assert r['unit']==unit and r['message']=='OK' and int(r['columns'])==1,k
        x=a[r['csv_columns']];assert np.isfinite(x).all(),k
        return x
    t=a['tgrid'];assert np.all(np.diff(t)>0) and t[0]==0 and t[-1]==120
    assert np.all(np.diff(p['t'])>0) and p['t'][0]==0 and p['t'][-1]==120
    ip=lambda k:np.interp(t,p['t'],p[k])
    C=f('Condenser.two_phase_fluid_1.mass','kg')
    E=f('Evaporator.two_phase_fluid_1.mass','kg')
    r={'case_id':d.name,'charge_initial_kg':C[0]+E[0],'charge_peak_to_peak_kg':np.ptp(C+E)}
    for k,x in [('cond',C),('evap',E)]:
        r[k+'_mass_initial_kg']=x[0]
        r[k+'_max_delta_kg']=max(abs(x-x[0]))
        r[k+'_mass_residual_max_kg']=max(abs(x-x[0]-ip(k+'_mass_delta')))
    r['mass_consistency_screen']=bool(r['charge_peak_to_peak_kg']<=1e-6 and max(r[k+'_mass_residual_max_kg'] for k in ['cond','evap'])<=1e-6)
    for H,k in [('Condenser','cond'),('Evaporator','evap')]:
        q=f(H+'.Q1','W')+f(H+'.Q2','W')
        r[k+'_wall_heat_pair_max_W']=max(abs(q))
        # Actual internal heat port fluxes. Not independent stored energy.
        for s,tag in [('two_phase_fluid_1','ref'),('thermal_liquid_2','water')]:
            b=H+'.'+s+'.'
            power=1000*(f(b+'Phi_A','kW')+f(b+'Phi_B','kW')+f(b+'Q','kW'))
            r[k+'_'+tag+'_net_power_final_W']=power[-1]
            r[k+'_'+tag+'_net_integral_J']=np.trapezoid(power,t)
    r['port_energy_integral_final_J']=p['energy_delta'][-1]
    r['port_energy_integral_peak_abs_J']=max(abs(p['energy_delta']))
    r['native_energy_sum_J']=sum(r[k+'_'+s+'_net_integral_J'] for k in ['cond','evap'] for s in ['ref','water'])
    r['native_port_energy_integral_difference_J']=r['native_energy_sum_J']-r['port_energy_integral_final_J']
    r['stored_energy_qualified']=False
    return r
if __name__=='__main__':
    out=[run(ROOT/'evidence'/k) for k in ['nominal','down','up','down_tight','up_tight']]
    with (ROOT/'audit'/'storage_audit.csv').open('w',newline='') as f:
        w=csv.DictWriter(f,fieldnames=out[0]);w.writeheader();w.writerows(out)
    for r in out:print(r)
