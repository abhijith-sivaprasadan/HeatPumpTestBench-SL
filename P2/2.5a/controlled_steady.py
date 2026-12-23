"""Steady 5 K superheat closure; solve required valve area, NOT controller dynamics."""
from coupled_cycle import *
def solve_control(b,n,start):
    def f(x):return evaluate([x[0],x[1],5.],b,n)[0][1:]
    opt=least_squares(f,start,bounds=([-15,30],[7,60]),xtol=1e-10,ftol=1e-10,gtol=1e-10,max_nfev=100)
    rr,r=evaluate([*opt.x,5.],b,n)
    scale=r['m_comp_kg_s']/r['m_valve_kg_s']*b['area_scale']
    rr,r=evaluate([*opt.x,5.],dict(b,area_scale=scale),n)
    ok=max(abs(rr))<1e-6 and min(r['pinch_c_K'],r['pinch_e_K'])>=.5 and 0<=r['quality_4']<=1 and .5<=scale<=1.5 and 0<r['eta_vol']<=1 and 1.5<=r['p_high_Pa']/r['p_low_Pa']<=8 and abs(r['energy_residual_W'])<1e-6 and min(r['Qc_W'],r['Qe_W'],r['shaft_W'])>0 and 275.15<=r['T_water_e_out_K']<=350 and 275.15<=r['T_water_c_out_K']<=350
    return dict(**r,required_area_scale=scale,status='PASS' if ok else 'REJECTED'),opt.x
def main():
    source=list(csv.DictReader((P/'results/coupled_cases.csv').open()))
    rows=[]
    for x in source:
        if x['case_id'].startswith('area_scale'):continue
        b={k:float(x[k]) for k in ('rpm','area_scale','mw_c','mw_e','tw_c','tw_e')}
        try:
            a,xa=solve_control(b,48,[2,40]);r,xr=solve_control(b,192,xa);alt,xt=solve_control(b,192,[1,41])
            conv=a['status']==r['status']==alt['status']=='PASS' and max(abs(xa-xr))<.05 and max(abs(xr-xt))<.01 and abs(a['Qc_W']/r['Qc_W']-1)<.001 and abs(a['required_area_scale']-r['required_area_scale'])<.001
            rows.append(dict(case_id=x['case_id'],**b,**r,converged=int(conv)))
        except Exception as exc:rows.append(dict(case_id=x['case_id'],**b,status='ERROR',converged=0,reason=str(exc)))
        print(rows[-1]['case_id'],rows[-1]['status'],rows[-1].get('required_area_scale'),rows[-1]['converged'],flush=True)
    keys=list(dict.fromkeys(k for r in rows for k in r))
    with (P/'results/superheat_target_cases.csv').open('w',newline='') as f:w=csv.DictWriter(f,keys);w.writeheader();w.writerows(rows)
    print('Steady setpoint feasibility:',sum(r['converged'] for r in rows),'/',len(rows))
if __name__=='__main__':main()
