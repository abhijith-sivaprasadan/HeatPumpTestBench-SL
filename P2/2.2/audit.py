"""Recompute the original acceptance and refinement gates from archived CSV signals."""
from pathlib import Path
import csv, io, zipfile, math, collections, json
p=Path(__file__).parent
def read(z,suffix):
    n=[n for n in z.namelist() if n.endswith('/'+suffix)]
    assert len(n)==1,suffix
    return list(csv.DictReader(io.StringIO(z.read(n[0]).decode())))
def num(row,key):
    result=float(row[key]); assert math.isfinite(result),(row['case_id'],key);return result
ref={r['case_id']:r for r in csv.DictReader((p/'reference/native_target_cases.csv').open())}
with zipfile.ZipFile(p/'evidence/P22B_original_host.zip') as z:
    assert z.testzip() is None
    original={r['case_id']:r for r in read(z,'qualification.csv')}
with zipfile.ZipFile(p/'evidence/P22C_refinement_host.zip') as z:
    assert z.testzip() is None
    rows=read(z,'sensitivity.csv')
    plan=read(z,'plan.csv')
    host=read(z,'convergence.csv')
    assert len([n for n in z.namelist() if n.endswith('_raw.mat')])==57
assert len(rows)==len(plan)==57
qlevels=(.01,.001,.0001,.00001)
expected={(c,q,360,'refinement') for c in ref for q in qlevels}
expected|={(c,1e-5,360,'solver_tight') for c in ref}
expected|={(c,q,s,'sink_probe') for c in ('case_01','case_04','case_08') for q in (.01,1e-5) for s in (340,380)}
actual={(r['case_id'],float(r['q_rev']),float(r['sink_K']),r['stage']):r for r in rows}
assert set(actual)==expected and len(actual)==57
# Verify each run exactly matches the prescribed solver settings and status.
for r in rows:
    a=ref[r['case_id']]
    f=lambda k:num(r,k)
    t=lambda k:float(a[k])
    tight=r['stage']=='solver_tight'
    assert (f('rel_tol'),f('abs_tol'),f('max_step'))==((1e-8,1e-10,.01) if tight else (1e-6,1e-8,.05))
    shaft=f('torque')*f('omega')
    energy=f('phi_out')-f('phi_in')-shaft
    assert abs(shaft-f('shaft_W'))<1e-8 and abs(energy-f('energy_residual_W'))<1e-7
    gate=all([r['steady']=='1',f('mdot_in')>0,f('mdot_out')>0,shaft>0,
        abs(f('mdot_in')/t('mdot_kg_s')-1)<=.02,abs(shaft/t('shaft_W')-1)<=.02,
        abs(f('torque')/t('torque_Nm')-1)<=.02,abs(f('T_out')-t('T_out_K'))<=1,
        abs(f('p_in')/t('p_in_Pa')-1)<=.005,abs(f('p_out')/t('p_out_Pa')-1)<=.005,
        abs(energy)<=max(1,.005*shaft),abs(f('mdot_out')-f('mdot_in'))<=max(1e-6,.001*f('mdot_in')),
        abs(f('omega')/(t('speed_rpm')*math.pi/30)-1)<=.001,abs(f('T_in')-t('T_in_K'))<=1])
    assert gate==(r['status']=='PASS'),r
def close(x,y,t=.1,rel=.001):
    return all(abs(num(x,k)-num(y,k))<=t for k in ('T_in','T_out')) and all(abs(num(x,k)/num(y,k)-1)<=rel for k in ('mdot_in','shaft_W'))
for c in ref:
    b=actual[c,.01,360,'refinement']; coarse=actual[c,1e-4,360,'refinement']; d=actual[c,1e-5,360,'refinement']; e=actual[c,1e-5,360,'solver_tight']
    assert close(b,original[c],.01,.0001) and b['status']==original[c]['status']
    assert close(coarse,d) and close(d,e) and d['status']==e['status']=='PASS'
    if c in ('case_01','case_04','case_08'):
        for s in (340,380):
            x=actual[c,1e-5,s,'sink_probe'];assert x['status']=='PASS' and close(x,d)
assert len(host)==9 and all(r['all_pass']=='1' for r in host)
print('PASS: 57 unique expected runs, 57 raw MAT archive entries, ZIP integrity.')
print('PASS: all exported status decisions independently recomputed; counts',dict(collections.Counter(r['status'] for r in rows)))
print('PASS: 9/9 fixed original limits at finest smoothing; all 9 baseline and convergence gates; all applicable sink gates.')
print('LIMITATION: final-window steadiness flag used as exported; raw SimulationOutput MAT objects not independently decoded here.')
