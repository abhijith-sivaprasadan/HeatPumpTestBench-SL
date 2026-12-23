"""P2.1 reference subcritical vapor-compression cycle. No hardware design claims."""
from dataclasses import dataclass,asdict
import CoolProp as CP
from CoolProp.CoolProp import PropsSI, PhaseSI
import math,csv,json,itertools
from pathlib import Path
ROOT=Path(__file__).resolve().parent
@dataclass(frozen=True)
class Case:
    fluid:str='R134a'; ambient_C:float=7.; supply_C:float=35.; evaporator_approach_K:float=5.; condenser_approach_K:float=5.; superheat_K:float=5.; subcool_K:float=3.; eta_is:float=.70; heat_W:float=8000.; aux_W:float=150.

def solve(c):
    if c.fluid not in ('R134a','R290','R32'): raise ValueError('unsupported benchmark fluid')
    vals=[v for k,v in asdict(c).items() if k!='fluid']
    if not all(math.isfinite(v) for v in vals) or not 0<c.eta_is<=1 or min(c.evaporator_approach_K,c.condenser_approach_K,c.superheat_K,c.subcool_K,c.heat_W)<=0 or c.aux_W<0: raise ValueError('invalid inputs')
    f='HEOS::'+c.fluid; te=c.ambient_C+273.15-c.evaporator_approach_K;tc=c.supply_C+273.15+c.condenser_approach_K
    if not PropsSI('Ttriple',f)+2<te<tc<PropsSI('Tcrit',f)-2: raise ValueError('outside subcritical saturation envelope')
    pe=PropsSI('P','T',te,'Q',1,f);pc=PropsSI('P','T',tc,'Q',0,f)
    def pt(p,t): return PropsSI('H','P',p,'T',t,f),PropsSI('S','P',p,'T',t,f)
    h1,s1=pt(pe,te+c.superheat_K);h2s=PropsSI('H','P',pc,'S',s1,f);h2=h1+(h2s-h1)/c.eta_is;h3,_=pt(pc,tc-c.subcool_K);h4=h3
    state=[]
    for i,p,h in [(1,pe,h1),(2,pc,h2),(3,pc,h3),(4,pe,h4)]:
        t=PropsSI('T','P',p,'H',h,f);s=PropsSI('S','P',p,'H',h,f);q=PropsSI('Q','P',p,'H',h,f);rho=PropsSI('D','P',p,'H',h,f)
        state.append(dict(state=i,p_Pa=p,T_C=t-273.15,h_J_kg=h,s_J_kgK=s,rho_kg_m3=rho,phase=PhaseSI('P',p,'H',h,f),quality=q if 0<=q<=1 else None))
    qe=h1-h4;w=h2-h1;qh=h2-h3
    if not min(qe,w,qh)>0: raise ValueError('nonpositive component heat/work')
    if not (state[0]['T_C']>te-273.15 and state[1]['T_C']>tc-273.15 and state[2]['T_C']<tc-273.15 and state[3]['quality'] is not None): raise ValueError('states outside intended topology')
    if state[1]['s_J_kgK']+1e-6<state[0]['s_J_kgK'] or state[3]['s_J_kgK']+1e-6<state[2]['s_J_kgK']: raise ValueError('adiabatic entropy inequality violated')
    mdot=c.heat_W/qh;cop=qh/w; compressor=mdot*w;evap=mdot*qe
    return {'inputs':asdict(c),'states':state,'T_evap_C':te-273.15,'T_cond_C':tc-273.15,'pressure_ratio':pc/pe,'mass_flow_kg_s':mdot,'compressor_W':compressor,'evap_W':evap,'heating_W':c.heat_W,'COP_cycle':cop,'COP_with_aux':c.heat_W/(compressor+c.aux_W),'energy_residual_W':c.heat_W-evap-compressor,'h2s_J_kg':h2s,'carnot_sat_COP_reference':tc/(tc-te)}

def clapeyron(fluid,temp_C):
    f='HEOS::'+fluid;t=temp_C+273.15;eps=.01
    sat=lambda key,q:PropsSI(key,'T',t,'Q',q,f)
    dp=(PropsSI('P','T',t+eps,'Q',0,f)-PropsSI('P','T',t-eps,'Q',0,f))/(2*eps)
    rhs=(sat('H',1)-sat('H',0))/(t*(1/sat('D',1)-1/sat('D',0)))
    return {'fluid':fluid,'T_C':temp_C,'dp_dT_Pa_K':dp,'clapeyron_Pa_K':rhs,'relative_error':abs(dp-rhs)/abs(rhs)}

def main():
    out=ROOT/'results';out.mkdir(exist_ok=True)
    nominal=solve(Case());(out/'nominal.json').write_text(json.dumps(nominal,indent=2))
    with (out/'nominal_states.csv').open('w',newline='') as f:
        w=csv.DictWriter(f,fieldnames=nominal['states'][0]);w.writeheader();w.writerows(nominal['states'])
    rows=[]
    for fluid,ambient,supply,eta in itertools.product(('R134a','R290','R32'),(-12,-7,2,7,12),(30,35,45,55),(.6,.7,.8)):
        c=Case(fluid=fluid,ambient_C=ambient,supply_C=supply,eta_is=eta)
        try:
            x=solve(c);rows.append({**asdict(c),'status':'OK',**{k:x[k] for k in ('T_evap_C','T_cond_C','pressure_ratio','mass_flow_kg_s','compressor_W','evap_W','heating_W','COP_cycle','COP_with_aux','energy_residual_W')},'discharge_C':x['states'][1]['T_C'],'reason':''})
        except (ValueError,RuntimeError) as e: rows.append({**asdict(c),'status':'REJECTED','reason':str(e)})
    columns=list(dict.fromkeys(k for row in rows for k in row));
    with (out/'envelope.csv').open('w',newline='') as f:
        w=csv.DictWriter(f,fieldnames=columns);w.writeheader();w.writerows(rows)
    cp=[clapeyron(f,t) for f,t in itertools.product(('R134a','R290','R32'),(-15,0,20,40,55))];assert max(x['relative_error'] for x in cp)<1e-5
    ok=[x for x in rows if x['status']=='OK'];assert len(ok)==len(rows),'unexpected rejected sweep case; inspect envelope.csv'
    assert max(abs(x['energy_residual_W']) for x in ok)<1e-8
    summary={'property_backend':'CoolProp HEOS','version':CP.__version__,'sweep_cases':len(rows),'solved':len(ok),'rejected':len(rows)-len(ok),'max_abs_energy_residual_W':max(abs(x['energy_residual_W']) for x in ok),'clapeyron_checks':cp,'max_clapeyron_relative_error':max(x['relative_error'] for x in cp),'scope':'idealized steady cycle with prescribed heat duty, not compressor map or appliance validation'}
    (out/'summary.json').write_text(json.dumps(summary,indent=2));print(json.dumps(nominal,indent=2));print(json.dumps(summary,indent=2))
if __name__=='__main__':main()
