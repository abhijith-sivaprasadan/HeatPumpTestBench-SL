"""Audit duplicate-time handling, preserving pre/post-event values. No qualification promotion."""
from pathlib import Path
import argparse, json
import numpy as np
import pandas as pd
ROOT=Path(__file__).resolve().parent
LIMIT=1e-6
VOLUMES=('c_ref','c_water','e_ref','e_water')
CASES=('nominal_tol_tight','nominal_step_tight','nominal_both_tight')
def native(t,x):
    t=np.asarray(t);x=np.asarray(x)
    assert len(t)==len(x)>1 and np.isfinite(t).all() and np.isfinite(x).all() and (np.diff(t)>=0).all()
    u,first,count=np.unique(t,return_index=True,return_counts=True)
    return u,x[first],x[first+count-1],len(t)-len(u)
def limits(s,g):
    """At a knot use first and last; between knots interpolate last-to-first."""
    t,a,b,_=s
    j=np.searchsorted(t,g,side='left')
    assert (g>=t[0]).all() and (g<=t[-1]).all()
    exact=t[np.minimum(j,len(t)-1)]==g
    j=np.clip(j,1,len(t)-1)
    y=b[j-1]+(a[j]-b[j-1])*(g-t[j-1])/(t[j]-t[j-1])
    i=np.searchsorted(t,g[exact])
    pre=y.copy();post=y.copy();pre[exact]=a[i];post[exact]=b[i]
    return pre,post
def balance(m,a,b,extra=None):
    g=np.unique(np.concatenate([m[0],a[0],b[0]]+([] if extra is None else [extra])))
    assert g[0]==m[0][0]==a[0][0]==b[0][0] and g[-1]==m[0][-1]==a[0][-1]==b[0][-1]
    ml,mr=limits(m,g);al,ar=limits(a,g);bl,br=limits(b,g)
    L=al+bl;R=ar+br
    integ=np.r_[0,np.cumsum(np.diff(g)*(R[:-1]+L[1:])/2)]
    before=ml-mr[0]-integ;after=mr-mr[0]-integ
    # Compare exact legacy convention (keep last, interpolate linearly).
    old=[np.interp(g,s[0],s[2]) for s in (m,a,b)]
    q=old[1]+old[2];I=np.r_[0,np.cumsum(np.diff(g)*(q[:-1]+q[1:])/2)]
    legacy=old[0]-old[0][0]-I
    # Include any interior extremum of linear mass minus integral of linear net flow.
    dt=np.diff(g); dq=L[1:]-R[:-1]; slope=(ml[1:]-mr[:-1])/dt
    with np.errstate(divide='ignore',invalid='ignore'):
        f=(slope-R[:-1])/dq
    ok=np.isfinite(f)&(f>0)&(f<1)
    ri=after[:-1][ok]+dt[ok]*(f[ok]*(slope[ok]-R[:-1][ok])-0.5*f[ok]**2*dq[ok])
    mx=max(np.max(abs(before)),np.max(abs(after)),np.max(abs(ri),initial=0))
    return dict(legacy_end_kg=float(legacy[-1]),legacy_peak_sampled_kg=float(max(abs(legacy))),event_peak_kg=float(mx),event_end_kg=float(after[-1]),event_candidate_pass=bool(mx<=LIMIT),duplicates=[s[3] for s in (m,a,b)],initial_mass_jump_kg=float(mr[0]-ml[0])),pd.DataFrame(dict(t_s=g,legacy_kg=legacy,event_before_kg=before,event_after_kg=after))
def read(p):
    d=pd.read_csv(p,float_precision='round_trip');return native(d.t_s,d.value)
def main(folder):
    h=json.loads((folder/'summary.json').read_text());assert h['completed_cases']==3 and not h['error'] and h['no_simulation']
    assert json.loads((folder/'input_manifest.json').read_text())==json.loads((ROOT/'input_manifest.json').read_text())
    reference=json.loads((ROOT/'refinement_reference.json').read_text())
    rows=[]
    for c in CASES:
        p=folder/c
        for v in VOLUMES:
            r,trace=balance(*(read(p/f'{v}_{k}.csv') for k in ('mass','mdot_A','mdot_B')),extra=np.linspace(0,420,8401))
            old=reference[c][v]['final_signed_residual_kg']
            r.update(case=c,volume=v,recorded_legacy_end_kg=old,legacy_end_matches=bool(abs(r['legacy_end_kg']-old)<=1e-10))
            rows.append(r);trace.to_csv(p/f'{v}_derived_balance.csv',index=False)
    complete=all(r['legacy_end_matches'] for r in rows)
    candidate=complete and all(r['event_candidate_pass'] for r in rows)
    report=dict(input_reconstruction_consistent=complete,event_handling_candidate=candidate,locked_limit_kg=LIMIT,qualification_promoted=False,results=rows)
    (folder/'native_independent_audit.json').write_text(json.dumps(report,indent=2)+'\n')
    print(json.dumps(report,indent=2))
if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('folder',type=Path);main(p.parse_args().folder)
