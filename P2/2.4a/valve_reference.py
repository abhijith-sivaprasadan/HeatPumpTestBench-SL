"""Steady adiabatic throttle + two illustrative pressure/flow laws.
No measured Cd or hardware geometry. Each law uses one synthetic effective-area calibration.
"""
from pathlib import Path
import csv,json,math
from functools import lru_cache
import numpy as np
from CoolProp.CoolProp import PropsSI
P=Path(__file__).parent
fluid='R134a'
ref=json.loads((P/'reference/cycle_nominal.json').read_text())
pin=ref['states'][2]['p_Pa']; pout_nom=ref['states'][3]['p_Pa']; m_nom=ref['mass_flow_kg_s']
Ts=PropsSI('T','P',pin,'Q',0,fluid)
RATIOS=sorted([.2,pout_nom/pin,.45,.6,.75,.9,.98,1.])
OUTLETS=np.array(RATIOS)*pin
def therm(pout,sub):
    if not 0<pout<=pin or sub<=0:raise ValueError('forward subcooled inlet only')
    T=Ts-sub; h=PropsSI('H','P',pin,'T',T,fluid);s=PropsSI('S','P',pin,'T',T,fluid);rho=PropsSI('D','P',pin,'T',T,fluid)
    hf=PropsSI('H','P',pout,'Q',0,fluid);hg=PropsSI('H','P',pout,'Q',1,fluid)
    q=(h-hf)/(hg-hf) if hf<=h<=hg else None
    tout=PropsSI('T','P',pout,'H',h,fluid);sout=PropsSI('S','P',pout,'H',h,fluid)
    return T,h,s,rho,q,tout,sout
@lru_cache(None)
def pressure_grid(sub,n):
    # Use one common grid per inlet condition and resolution, with every requested
    # outlet explicitly present. The admissible set for a higher back pressure
    # is then a subset of the set for a lower back pressure.
    _,h,s,_,*_=therm(pout_nom,sub)
    ps=np.unique(np.r_[np.linspace(min(OUTLETS),pin,n),OUTLETS,pin])
    hs=PropsSI('H','P',ps,'S',s,fluid);rs=PropsSI('D','P',ps,'S',s,fluid)
    g=rs*np.sqrt(2*np.maximum(0,h-hs))
    g[ps==pin]=0
    return ps,g
def flux(pout,sub,n):
    if not min(OUTLETS)<=pout<=pin:raise ValueError('outside declared pressure grid')
    if pout==pin:return 0.,pin
    ps,g=pressure_grid(sub,n)
    i=np.flatnonzero(ps>=pout)
    j=i[int(np.argmax(g[i]))]
    return float(g[j]),float(ps[j])
def bern(pout,sub):
    rho=therm(pout,sub)[3];return math.sqrt(2*rho*(pin-pout))
def main():
    H,pc=flux(pout_nom,3,3201);B=bern(pout_nom,3)
    aH=m_nom/H;aB=m_nom/B
    nominal={'pin_Pa':pin,'pout_Pa':pout_nom,'T_in_K':Ts-3,'m_nom_kg_s':m_nom,'effective_area_HEM_m2':aH,'effective_area_Bernoulli_m2':aB,
    'HEM_throat_pressure_Pa':pc,'calibration':'one nominal point per model; effective Cd*A, not measured area'}
    rows=[]
    for sub in [2,3,7]:
        for ratio in RATIOS:
            po=ratio*pin
            t,h,s,rho,q,to,so=therm(po,sub);g,pt=flux(po,sub,3201);g0,_=flux(po,sub,801);gb=bern(po,sub)
            assert abs(g-g0)<=max(.1,.003*g)
            assert so>=s-1e-7
            for scale in [.5,1,1.5]:
                rows.append(dict(subcool_K=sub,pressure_ratio=ratio,area_scale=scale,p_in_Pa=pin,p_out_Pa=po,T_in_K=t,h_in_Jkg=h,h_out_Jkg=h,T_out_K=to,quality_out=q if q is not None else '',phase_out='two_phase' if q is not None else 'single_phase',delta_s_JkgK=so-s,HEM_throat_Pa=pt,HEM_mass_kg_s=aH*scale*g,Bernoulli_mass_kg_s=aB*scale*gb,HEM_grid_relative_error=abs(g-g0)/g if g else 0))
    assert len(rows)==72
    for sub in [2,3,7]:
        for area in [.5,1,1.5]:
            r=[x for x in rows if x['subcool_K']==sub and x['area_scale']==area]
            for k in ['HEM_mass_kg_s','Bernoulli_mass_kg_s']:
                assert all(r[i][k]>=r[i+1][k]-1e-12 for i in range(len(r)-1))
            assert r[-1]['HEM_mass_kg_s']==r[-1]['Bernoulli_mass_kg_s']==0
    exact=next(x for x in rows if x['subcool_K']==3 and x['area_scale']==1 and x['p_out_Pa']==pout_nom)
    assert abs(exact['HEM_mass_kg_s']-m_nom)<1e-10 and abs(exact['Bernoulli_mass_kg_s']-m_nom)<1e-10
    assert abs(exact['quality_out']-ref['states'][3]['quality'])<1e-8
    with (P/'reference/valve_cases.csv').open('w',newline='') as f:
        w=csv.DictWriter(f,fieldnames=rows[0]);w.writeheader();w.writerows(rows)
    (P/'reference/valve_nominal.json').write_text(json.dumps(nominal,indent=2))
    print('72/72 generated; grid convergence, forward monotonicity, zero pressure difference, entropy and nominal consistency PASS')
    print(nominal);print(exact)
if __name__=='__main__':main()
