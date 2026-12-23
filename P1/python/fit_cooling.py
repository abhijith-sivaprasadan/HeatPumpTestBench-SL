"""Fit lumped loss coefficient on one measured run, evaluate another.
Input CSV must come from an actual passive cooling experiment; no synthetic fallback."""
import argparse,csv,numpy as np
from scipy.optimize import least_squares
def main():
 ap=argparse.ArgumentParser();ap.add_argument('csv');ap.add_argument('--train',required=True);ap.add_argument('--holdout',required=True);a=ap.parse_args()
 if a.train==a.holdout:raise ValueError('distinct runs required')
 with open(a.csv) as f: rows=list(csv.DictReader(f))
 def get(id):
  rr=sorted([r for r in rows if r['run_id']==id],key=lambda r:float(r['time_s']))
  if len(rr)<4:raise ValueError('at least four measured observations per run')
  t,T,A,m=np.array([[float(r[k]) for k in ['time_s','water_temp_C','ambient_temp_C','water_mass_kg']] for r in rr]).T
  if not np.all(np.isfinite([t,T,A,m])) or np.any(np.diff(t)<=0) or np.any(m<=0) or np.ptp(m)>1e-6:raise ValueError('invalid metadata')
  # restrict analytical prediction to approximately constant ambient
  if np.ptp(A)>0.5:raise ValueError('ambient not approximately constant, use time varying ODE')
  if T[0]<=np.mean(A)+1:raise ValueError('initial temperature excess too small')
  return t-t[0],T,np.mean(A),m[0],rr[0]['insulation_label']
 def predict(d,ua):
  t,T,A,m,_=d
  return A+(T[0]-A)*np.exp(-ua*t/(m*4180))
 d=get(a.train);h=get(a.holdout)
 if d[4]!=h[4]:raise ValueError('fit and holdout must use same insulation configuration')
 fit=least_squares(lambda p:predict(d,p[0])-d[1],x0=[1],bounds=([0.001],[100]))
 print('UA_W_per_K',fit.x[0],'train_RMSE_C',np.sqrt(np.mean((predict(d,fit.x[0])-d[1])**2)),'holdout_RMSE_C',np.sqrt(np.mean((predict(h,fit.x[0])-h[1])**2)))
if __name__=='__main__':main()
