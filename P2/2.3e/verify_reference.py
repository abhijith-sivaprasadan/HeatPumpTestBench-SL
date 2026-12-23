"""Generate fixed-pressure property tables; independent piecewise-linear exact-UA rating.
Requires CoolProp 7.2.0 and numpy. Run from any directory.
"""
from pathlib import Path
import csv,json,math
import numpy as np
from CoolProp.CoolProp import PropsSI
P=Path(__file__).parent
nom=json.loads((P/'reference/nominal.json').read_text())
def rows(path):
    with path.open() as f:return list(csv.DictReader(f))
def write(path,r):
    with path.open('w',newline='') as f:
        w=csv.DictWriter(f,fieldnames=list(r[0]));w.writeheader();w.writerows(r)
def make_curve(p,n):
    hf=PropsSI('H','P',p,'Q',0,'R134a');hg=PropsSI('H','P',p,'Q',1,'R134a')
    ts=PropsSI('T','P',p,'Q',0,'R134a')
    lo=PropsSI('H','P',p,'T',ts-45,'R134a');hi=PropsSI('H','P',p,'T',ts+80,'R134a')
    h=np.r_[np.linspace(lo,hf,n),hg,np.linspace(hg,hi,n)[1:]]
    t=np.array([PropsSI('T','P',p,'H',float(x),'R134a') for x in h]);t[n-1:n+1]=ts
    return h,t
def rate(c,h,t):
    s=-1 if c['name']=='condenser' else 1
    hi,mr,mw,tw,ua=[float(c[k]) for k in ('hin','mr','mw','tw','ua')]
    if not all(math.isfinite(x) and x>0 for x in (mr,mw,tw,ua)) or not h[0]<=hi<=h[-1]:raise ValueError('input domain')
    C=mw*4180.; x=(h-hi)*mr/s; x=np.sort(x[x>0]); upper=float(x[-1])
    def at(Q):
        q=np.r_[0.,x[x<Q],Q];tr=np.interp(hi+s*q/mr,h,t);w=tw-s*(Q-q)/C
        d=s*(w-tr);pin=float(d.min())
        if pin<=0:return pin,math.inf,tr,w
        da=np.diff(d);rel=da/d[:-1];fac=np.ones_like(rel);ok=np.abs(rel)>1e-8;fac[ok]=np.log1p(rel[ok])/rel[ok];fac[~ok]=1-rel[~ok]/2+rel[~ok]**2/3
        return pin,float(np.sum(np.diff(q)*fac/d[:-1])),tr,w
    if at(0)[0]<=.5:raise ValueError('inlet approach')
    lo=0.;up=upper
    for _ in range(60):
        m=(lo+up)/2
        if at(m)[0]>=.5:lo=m
        else:up=m
    bound=lo
    if at(bound)[1]<ua:raise ValueError('UA beyond admissible domain')
    lo=0.;up=bound
    for _ in range(60):
        m=(lo+up)/2
        if at(m)[1]<ua:lo=m
        else:up=m
    Q=(lo+up)/2;pin,ach,tr,w=at(Q);hout=hi+s*Q/mr;wo=w[0]
    if not 275.15<=wo<=350:raise ValueError('water outlet domain')
    return dict(Q_W=Q,Tr_K=float(tr[-1]),Tw_K=float(wo),pinch_K=pin,UA_WK=ach,balance_W=mr*s*(hout-hi)+s*C*(wo-tw))
def main():
    cases=[]
    for r in rows(P/'reference/water_flow_sweep.csv'):
        c=nom[r['name']]['inputs'].copy();c.update(mw=float(r['mw']),case_id='sweep_'+r['case_id'])
        cases.append(dict(**c,Q_ref=float(r['Q_W']),Tr_ref=float(r['T_r_out_K']),Tw_ref=float(r['T_w_out_K']),pinch_ref=float(r['pinch_K'])))
    for r in rows(P/'reference/native_target_cases.csv'):
        c={k:float(r[k]) for k in ['p','hin','mr','mw','tw','ua']};c.update(name=r['name'],case_id='design_'+r['case_id'])
        cases.append(dict(**c,Q_ref=float(r['Q_W']),Tr_ref=float(r['T_r_out_K']),Tw_ref=float(r['T_w_out_K']),pinch_ref=float(r['pinch_K'])))
    write(P/'reference/cases.csv',cases)
    curves={}
    for name,nm in nom.items():
        p=nm['inputs']['p']
        for n in (100,400,1600):
            h,t=make_curve(p,n);curves[name,n]=(h,t)
            write(P/f'reference/{name}_{n}.csv',[dict(h_Jkg=a,T_K=b) for a,b in zip(h,t)])
    results=[]
    for c in cases:
        for n in (100,400,1600):
            assert c['p']==nom[c['name']]['inputs']['p']
            r=rate(c,*curves[c['name'],n]);results.append(dict(case_id=c['case_id'],name=c['name'],resolution=n,**r))
    write(P/'evidence/python_rating.csv',results)
    fine=results[2::3];mid=results[1::3]
    assert len(fine)==len(cases)==34
    for c,r,m in zip(cases,fine,mid):
        assert abs(r['Q_W']/c['Q_ref']-1)<.001 and abs(r['Tr_K']-c['Tr_ref'])<.05 and abs(r['Tw_K']-c['Tw_ref'])<.05
        assert abs(r['Q_W']/m['Q_W']-1)<.0005 and abs(r['Tr_K']-m['Tr_K'])<.02 and abs(r['Tw_K']-m['Tw_K'])<.02
        assert r['pinch_K']>=.5 and abs(r['balance_W'])<1e-6 and abs(r['UA_WK']/c['ua']-1)<1e-8
    for change in (dict(mw=0),dict(tw=340),dict(ua=1e9)):
        c=cases[0].copy();c.update(change)
        try: rate(c,*curves[c['name'],1600])
        except ValueError: pass
        else: raise AssertionError('invalid case accepted')
    print('34/34 reference comparisons and fine/medium convergence PASS; 3/3 invalid-input rejection PASS')
    print('max duty difference W',max(abs(c['Q_ref']-r['Q_W']) for c,r in zip(cases,fine)))
    print('min local approach K',min(r['pinch_K'] for r in fine))
if __name__=='__main__':main()
