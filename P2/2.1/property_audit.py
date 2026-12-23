"""Compare sampled Simscape saturation table nodes with CoolProp HEOS.
No calibration or changing tolerances based on output. Not experimental validation.
"""
import argparse,csv,hashlib,json,math
from pathlib import Path
import CoolProp as CP
from CoolProp.CoolProp import PropsSI
ROOT=Path(__file__).resolve().parent
# Engineering cross-check tolerances, not refrigerant standard or appliance criteria.
LIMITS={'temperature_K':.10,'specific_volume_rel':.005,'latent_heat_rel':.005,'entropy_jump_rel':.005,'relative_h_offset_Jkg':500.,'relative_s_offset_JkgK':2.,'identity_Jkg':1e-5,'temperature_phase_gap_K':1e-8}
COLS='pressure_Pa T_liq_K T_vap_K u_liq_Jkg u_vap_Jkg v_liq_m3kg v_vap_m3kg h_liq_Jkg h_vap_Jkg s_liq_JkgK s_vap_JkgK latent_heat_Jkg'.split()
def rel(a,b):return abs(a-b)/abs(b)
def audit(path):
    with path.open(newline='') as f:
        rd=csv.DictReader(f);assert rd.fieldnames==COLS;raw=[{k:float(v) for k,v in x.items()} for x in rd]
    assert len(raw)==6 and all(math.isfinite(v) for r in raw for v in r.values())
    assert all(1e5<r['pressure_Pa']<2.1e6 for r in raw)
    assert all(a['pressure_Pa']<b['pressure_Pa'] for a,b in zip(raw,raw[1:]))
    rows=[];anchor_h=anchor_s=None
    for r in raw:
        p=r['pressure_Pa'];f='HEOS::R134a';t=PropsSI('T','P',p,'Q',0,f)
        H=[PropsSI('H','P',p,'Q',q,f) for q in (0,1)];S=[PropsSI('S','P',p,'Q',q,f) for q in (0,1)];V=[1/PropsSI('D','P',p,'Q',q,f) for q in (0,1)]
        ML=[r['h_liq_Jkg'],r['h_vap_Jkg']];MS=[r['s_liq_JkgK'],r['s_vap_JkgK']];MV=[r['v_liq_m3kg'],r['v_vap_m3kg']];assert 0<MV[0]<MV[1] and ML[1]>ML[0] and MS[1]>MS[0]
        if anchor_h is None:anchor_h=ML[0]-H[0];anchor_s=MS[0]-S[0]
        hfg=H[1]-H[0];sfg=S[1]-S[0]
        ident=max(abs(ML[0]-r['u_liq_Jkg']-p*MV[0]),abs(ML[1]-r['u_vap_Jkg']-p*MV[1]),abs(ML[1]-ML[0]-r['latent_heat_Jkg']),abs(r['latent_heat_Jkg']-r['T_liq_K']*(MS[1]-MS[0])))
        metrics={'temperature_K':max(abs(r['T_liq_K']-t),abs(r['T_vap_K']-t)),'specific_volume_rel':max(rel(a,b) for a,b in zip(MV,V)),'latent_heat_rel':rel(r['latent_heat_Jkg'],hfg),'entropy_jump_rel':rel(MS[1]-MS[0],sfg),'relative_h_offset_Jkg':max(abs(a-b-anchor_h) for a,b in zip(ML,H)),'relative_s_offset_JkgK':max(abs(a-b-anchor_s) for a,b in zip(MS,S)),'identity_Jkg':ident,'temperature_phase_gap_K':abs(r['T_liq_K']-r['T_vap_K'])}
        rows.append({'pressure_Pa':p,'MATLAB_T_K':r['T_liq_K'],'CoolProp_T_K':t,'MATLAB_rho_liq':1/MV[0],'CoolProp_rho_liq':1/V[0],'MATLAB_rho_vap':1/MV[1],'CoolProp_rho_vap':1/V[1],'MATLAB_latent_Jkg':r['latent_heat_Jkg'],'CoolProp_latent_Jkg':hfg,'MATLAB_entropy_jump':MS[1]-MS[0],'CoolProp_entropy_jump':sfg,'h_liq_raw_offset_Jkg':ML[0]-H[0],'h_vap_raw_offset_Jkg':ML[1]-H[1],'s_liq_raw_offset_JkgK':MS[0]-S[0],'s_vap_raw_offset_JkgK':MS[1]-S[1],**metrics,'status':'PASS' if all(metrics[k]<=LIMITS[k] for k in LIMITS) else 'FAIL'})
    maxima={k:max(r[k] for r in rows) for k in LIMITS};summary={'backend':'CoolProp HEOS','version':CP.__version__,'source_sha256':hashlib.sha256(path.read_bytes()).hexdigest(),'points':len(rows),'passed':sum(r['status']=='PASS' for r in rows),'limits':LIMITS,'maxima':maxima,'enthalpy_reference_anchor_Jkg':anchor_h,'entropy_reference_anchor_JkgK':anchor_s,'scope':'six saturation nodes only; common EOS lineage possible; not independent experimental validation'}
    return rows,summary
if __name__=='__main__':
    ap=argparse.ArgumentParser();ap.add_argument('csv',type=Path,nargs='?',default=ROOT/'evidence/P2_R134a_MATLAB_Properties.csv');a=ap.parse_args();rows,s=audit(a.csv);out=ROOT/'results';out.mkdir(exist_ok=True)
    with (out/'property_comparison.csv').open('w',newline='') as f:
        w=csv.DictWriter(f,fieldnames=rows[0]);w.writeheader();w.writerows(rows)
    (out/'property_audit.json').write_text(json.dumps(s,indent=2));print(json.dumps(s,indent=2));assert s['passed']==s['points'],'Property audit failed; inspect CSV'
