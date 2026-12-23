"""Steady coupled R134a cycle, fixed subcooling closure; no refrigerant inventory model."""
from pathlib import Path
import math,csv,json
import numpy as np
from scipy.optimize import least_squares
from CoolProp.CoolProp import PropsSI
P=Path(__file__).parent
def read(n):return json.loads((P/'reference'/n).read_text())
C=read('compressor_nominal.json')['component'];H=read('hx_nominal.json');V=read('valve_nominal.json');R=read('cycle_nominal.json')
F='R134a';mn=R['mass_flow_kg_s']
def prop(k,*args):return PropsSI(k,*args,F)
def hx(p,hin,hout,m,mw,tw,n):
    # sign +1 evaporating; -1 condensing. Analytical integral of reciprocal
    # local approach using piecewise-linear T(h) and counterflow water balance.
    s=1 if hout>hin else -1;Q=m*abs(hout-hin)
    hf=prop('H','P',p,'Q',0);hg=prop('H','P',p,'Q',1)
    cuts=sorted([0.,Q]+[q for h in (hf,hg) if 0<(q:=m*(h-hin)/s)<Q])
    q=np.concatenate([np.linspace(a,b,n,endpoint=False) for a,b in zip(cuts,cuts[1:])]+[np.array([Q])])
    tr=prop('T','P',p,'H',hin+s*q/m)
    w=tw-s*(Q-q)/(mw*4180.)
    d=s*(w-tr);pin=float(d.min())
    # Residual extension used only during nonlinear iteration; final feasibility
    # requires pin>=0.5 K, eliminating any clipped evaluation from accepted roots.
    d=np.maximum(d,.05)
    z=np.diff(d)/d[:-1];f=np.ones_like(z);mask=np.abs(z)>1e-8
    f[mask]=np.log1p(z[mask])/z[mask];f[~mask]=1-z[~mask]/2+z[~mask]**2/3
    return Q,float(np.sum(np.diff(q)*f/d[:-1])),pin,float(w[0])
def evaluate(x,b,n):
    te,tc,sh=x;pe=prop('P','T',te+273.15,'Q',1);pc=prop('P','T',tc+273.15,'Q',0)
    t1=te+273.15+sh;t3=tc+273.15-3.
    h1=prop('H','P',pe,'T',t1);s1=prop('S','P',pe,'T',t1);rho1=prop('D','P',pe,'T',t1)
    h2=h1+(prop('H','P',pc,'S',s1)-h1)/C['eta_is'];t2=prop('T','P',pc,'H',h2)
    rho2=prop('D','P',pc,'H',h2)
    eta=1+C['clearance_ratio']*(1-rho2/rho1)
    if eta<=0:raise ValueError('nonpositive volumetric efficiency')
    m=C['displacement_m3_rev']*b['rpm']/60*rho1*eta
    h3=prop('H','P',pc,'T',t3);rho3=prop('D','P',pc,'T',t3)
    mv=V['effective_area_Bernoulli_m2']*b['area_scale']*math.sqrt(2*rho3*(pc-pe))
    qc,uc,pinc,twc=hx(pc,h2,h3,m,b['mw_c'],b['tw_c'],n)
    qe,ue,pine,twe=hx(pe,h3,h1,m,b['mw_e'],b['tw_e'],n)
    shaft=m*(h2-h1);res=np.array([(m-mv)/mn,uc/H['condenser']['inputs']['ua']-1,ue/H['evaporator']['inputs']['ua']-1])
    hf=prop('H','P',pe,'Q',0);hg=prop('H','P',pe,'Q',1);q4=(h3-hf)/(hg-hf)
    return res,dict(te_C=te,tc_C=tc,superheat_K=sh,p_low_Pa=pe,p_high_Pa=pc,m_comp_kg_s=m,m_valve_kg_s=mv,h1_Jkg=h1,h2_Jkg=h2,h3_Jkg=h3,h4_Jkg=h3,T_discharge_K=t2,eta_vol=eta,quality_4=q4,Qc_W=qc,Qe_W=qe,shaft_W=shaft,COP_cycle=qc/shaft,COP_electric_with_aux=qc/(shaft/C['eta_motor']+150),pinch_c_K=pinc,pinch_e_K=pine,T_water_c_out_K=twc,T_water_e_out_K=twe,energy_residual_W=qc-qe-shaft,max_scaled_residual=float(np.max(np.abs(res))),mass_residual_kg_s=m-mv,UA_c_WK=uc,UA_e_WK=ue)
def solve(b,n,start):
    def fun(x):
        try:return evaluate(x,b,n)[0]
        except (RuntimeError,ValueError,OverflowError):return np.array([10.,10.,10.])
    opt=least_squares(fun,start,bounds=([-15,30,3],[7,60,15]),xtol=1e-10,ftol=1e-10,gtol=1e-10,max_nfev=100)
    rr,out=evaluate(opt.x,b,n)
    out.update(status='PASS',reason='',nfev=opt.nfev)
    checks={'root':max(abs(rr))<1e-6,'positive duties':out['Qc_W']>0 and out['Qe_W']>0 and out['shaft_W']>0,'pinch':min(out['pinch_c_K'],out['pinch_e_K'])>=.5,'phase':0<=out['quality_4']<=1,'compressor map':0<out['eta_vol']<=1 and 1.5<=out['p_high_Pa']/out['p_low_Pa']<=8,'energy':abs(out['energy_residual_W'])<1e-6,'water domain':275.15<=out['T_water_e_out_K']<=350 and 275.15<=out['T_water_c_out_K']<=350}
    if not all(checks.values()):out.update(status='REJECTED',reason='; '.join(k for k,v in checks.items() if not v))
    return out,opt.x
def main():
    c=H['condenser']['inputs'];e=H['evaporator']['inputs']
    base=dict(rpm=3000.,area_scale=1.,mw_c=c['mw'],mw_e=e['mw'],tw_c=c['tw'],tw_e=e['tw'])
    plan=[dict(case_id='nominal',**base)]
    for key,vals in [('rpm',[2700,3300]),('area_scale',[.9,1.1]),('tw_c',[c['tw']-2,c['tw']+2]),('tw_e',[e['tw']-2,e['tw']+2]),('mw_c',[c['mw']*.9,c['mw']*1.1]),('mw_e',[e['mw']*.9,e['mw']*1.1])]:
        for v in vals:plan.append(dict(base,case_id=f'{key}_{v:.5g}',**{key:v}))
    rows=[]
    for b in plan:
        try:
            a,x=solve(b,48,[2,40,5]);f,xx=solve(b,192,x);alt,_=solve(b,192,[1,41,6])
            convergence=a['status']==f['status']==alt['status']=='PASS' and max(abs(x-xx))<.05 and max(abs(f[k]-alt[k]) for k in ('te_C','tc_C','superheat_K'))<.01 and abs(a['Qc_W']/f['Qc_W']-1)<.001
            rows.append(dict(**b,**f,converged=int(convergence),coarse_delta_Qc_W=abs(a['Qc_W']-f['Qc_W'])))
        except Exception as exc:rows.append(dict(**b,status='ERROR',reason=str(exc),converged=0))
        print(b['case_id'],rows[-1]['status'],rows[-1]['reason'],rows[-1].get('Qc_W'),rows[-1]['converged'],flush=True)
    keys=list(dict.fromkeys(k for r in rows for k in r))
    with (P/'results/coupled_cases.csv').open('w',newline='') as f:w=csv.DictWriter(f,keys);w.writeheader();w.writerows(rows)
    n=rows[0];assert n['status']=='PASS' and n['converged']==1
    assert abs(n['Qc_W']/8000-1)<.001 and abs(n['Qe_W']/R['evap_W']-1)<.001
    summary=dict(attempted=len(rows),physical_roots=sum(r['status']=='PASS' for r in rows),converged=sum(r['converged'] for r in rows),nominal_pass=True,scope='steady synthetic subcooling closure, not refrigerant-charge or dynamic model')
    (P/'results/summary.json').write_text(json.dumps(summary,indent=2));print(summary)
if __name__=='__main__':main()
