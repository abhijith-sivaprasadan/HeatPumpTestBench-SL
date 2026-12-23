"""Independent portable qualification checks. Does NOT execute MATLAB or Simulink."""
import argparse, csv, hashlib, json
from pathlib import Path
import numpy as np
import reference as r
ROOT=Path(__file__).resolve().parents[1]
GOLD=ROOT/'p1'/'golden'
TOL=np.array([0,1e-8,1e-8,1e-8,0,0,0,0,1e-10,1e-6,1e-6,1e-6,1e-6,1e-6,1e-5,0])

def check(a,b):
    if a.shape!=b.shape or a.ndim!=2 or a.shape[1]!=16 or not len(a): raise ValueError('trace shape')
    if not (np.isfinite(a).all() and np.isfinite(b).all()): raise ValueError('nonfinite trace')
    return np.max(np.abs(a-b),axis=0)<=TOL

def negative_checks():
    a=np.zeros((3,16)); a[:,0]=np.arange(3)
    assert check(a,a).all()
    for col,delta in [(0,.25),(1,1e-4),(4,1),(5,1),(6,1),(7,1),(9,1e-3),(14,1e-4),(15,1)]:
        b=a.copy(); b[1,col]+=delta; assert not check(a,b).all(),col
    b=a.copy(); b[1,1]+=1e-10; assert check(a,b).all()
    for b in [a[:-1],a[:,:-1],np.where(np.eye(3,16),np.nan,a),np.where(np.eye(3,16),np.inf,a)]:
        try: check(a,b)
        except ValueError: pass
        else: raise AssertionError('malformed trace accepted')
    return 16

def continuum():
    # Constant heating at nominal flow; emitter stays positive, controller never switches.
    # Exact affine 2-state thermal dynamics, independently constructed from energy equations.
    p=r.P.copy(); Cw,Cr,Uw,Ur,Ue=p[1:6]; q=p[6]; Ta=7.; Tenv=20.
    A=np.array([[-(Uw+Ue)/Cw,Ue/Cw],[Ue/Cr,-(Ue+Ur)/Cr]])
    b=np.array([(q+Uw*Tenv)/Cw,Ur*Ta/Cr]); initial=np.array([30.,19.]); duration=900.
    steady=np.linalg.solve(A,-b); ev,V=np.linalg.eig(A)
    exact=steady+V@(np.exp(ev*duration)*np.linalg.solve(V,initial-steady))
    rows=[]
    for dt in [4,2,1,.5,.25,.125]:
        pp=p.copy(); pp[0]=dt; t=np.arange(0,duration+dt/2,dt)
        u=np.tile([Ta,53,1,1,0,1,0,1,1,0],(len(t),1)); x=np.array([*initial,2.,0.,0.,0.]); y=r.simulate(u,x,pp)
        assert np.all(y[:,5]==1) and np.all(y[:,0]>y[:,1]),'linear-regime assumptions violated'
        e=float(np.max(np.abs(y[-1,:2]-exact)))
        rows.append(dict(dt_s=dt,tank_C=float(y[-1,0]),room_C=float(y[-1,1]),max_error_K=e))
    for i in range(1,len(rows)):
        rows[i]['observed_order']=float(np.log2(rows[i-1]['max_error_K']/rows[i]['max_error_K']))
        assert .98<rows[i]['observed_order']<1.03, rows[i]
    assert rows[2]['max_error_K']<.02,rows[2]
    return {'exact_tank_C':float(exact[0]),'exact_room_C':float(exact[1]),'study':rows,'scope':'forced continuous heating, fixed ambient; not switched-mode convergence'}

def main():
    ap=argparse.ArgumentParser(); ap.add_argument('--host-run',type=Path); args=ap.parse_args()
    expected={x['case_id']:x['status'] for x in csv.DictReader((GOLD/'expected.csv').open())}
    assert list(expected)==r.NAMES and list(expected.values()).count('PASS')==8 and list(expected.values()).count('OBSERVED')==3
    rows=[]
    for n in r.NAMES:
        path=GOLD/f'{n}.csv'; assert path.read_text().splitlines()[0]==','.join(r.COLS)
        g=np.loadtxt(path,delimiter=',',skiprows=1); t,u,x=r.scenario(n); y=r.simulate(u,x)
        assert check(np.c_[t,y],g).all(),n
        verdict,_=r.assess(n,t,y); assert verdict==expected[n],n
        if args.host_run:
            for k in ['matlab','simulink']:
                h=np.loadtxt(args.host_run/f'{n}_{k}.csv',delimiter=','); assert check(h,g).all(),(n,k)
                assert r.assess(n,h[:,0],h[:,1:])[0]==expected[n],(n,k)
        rows.append({'case':n,'status':verdict,'samples':len(t),'sha256':hashlib.sha256(path.read_bytes()).hexdigest()})
    if args.host_run:
        gates=dict((row['name'],row['status']) for row in csv.DictReader((args.host_run/'gates.csv').open()))
        assert set(gates)=={'comparator','matlab_reference','continuum','simulink_license','model_compile','simulink_equivalence','overall'} and all(v=='PASS' for v in gates.values()),gates
        assert (args.host_run/'HeatPump_L0_P1.slx').is_file(), 'missing generated model'
        host_cont=list(csv.DictReader((args.host_run/'continuum.csv').open()))
        local_cont=continuum()['study']; assert len(host_cont)==len(local_cont)
        for h,l in zip(host_cont,local_cont):
            for key in ('dt_s','tank_C','room_C','max_error_K'):
                assert abs(float(h[key])-l[key])<1e-8,(key,h,l)
            if 'observed_order' in l: assert abs(float(h['observed_order'])-l['observed_order'])<1e-6
    result={'scope':'portable Python verification; host traces independently checked only if supplied','host_run_checked':bool(args.host_run),'comparator_checks':negative_checks(),'cases':rows,'continuum':continuum()}
    out=args.host_run/'python_audit.json' if args.host_run else ROOT/'results'/'p1_portable.json'; out.parent.mkdir(parents=True,exist_ok=True); out.write_text(json.dumps(result,indent=2)); print(json.dumps(result,indent=2))
if __name__=='__main__':main()
