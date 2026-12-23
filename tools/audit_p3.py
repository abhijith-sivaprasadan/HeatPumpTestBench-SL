"""Evidence integrity / accounting checks only; does not execute MATLAB."""
import csv,json,math
from pathlib import Path
R=Path(__file__).resolve().parents[1]/'evidence'/'host'
def summary(p):return json.loads((R/p/'summary.json').read_text())
def rows(p):return list(csv.DictReader((R/p/'cases.csv').open()))
def check(x,msg):
 if not x: raise AssertionError(msg)
 print('PASS:',msg)
a=summary('P3.1');r=rows('P3.1')
check(a['completed']==len(r)==6 and sum(int(x['control_screen']) for x in r)==5,'P3.1 six completed, five screens')
a=summary('P3.2a');r=rows('P3.2a')
check(a['passed']==len(r)==53 and all(x['status']=='PASS' and float(x['mismatch'])==0 for x in r),'P3.2a 53 matched scenarios')
check(a['classifier_matrix_pass']==a['classifier_matrix_expected']==1250,'P3.2a classifier summary counts')
a=summary('P3.2b');r=rows('P3.2b')
check(len(r)==a['attempted']==7 and sum(x['status']=='PASS' for x in r)==6 and not a['zero_speed_qualification'],'P3.2b interface-only scope')
a=summary('P3.2c');r=rows('P3.2c')
check(len(r)==7 and sum(x['status']=='PASS' for x in r)==3 and not a['shutdown_qualification'],'P3.2c mapped passes, shutdown open')
a=summary('P3.2d');r=rows('P3.2d');d={x['case_id']:x for x in r}
check(len(r)==9 and sum(x['status']=='PASS' for x in r)==6 and a['boundary_passes']==2,'P3.2d six passes / three flagged')
diff=abs(float(d['edge_2700_slow']['min_post_SH_K'])-float(d['edge_2700_tight']['min_post_SH_K']))
check(math.isclose(diff,a['post_fault_min_SH_refinement_difference_K'],abs_tol=1e-12),'P3.2d refinement summary matches case rows')
check(all(float(d[k]['min_active_SH_K'])<3 and d[k]['status']=='FLAGGED' for k in ('evaporator_flow_low','source_colder','combined_boundary')),'P3.2d physical flags preserved')
attempt=R/'P3.3'/'attempt_01'
a=json.loads((attempt/'summary.json').read_text())
with (attempt/'cases.csv').open() as f:r=list(csv.DictReader(f))
check(a['build_ok'] and a['attempted']==len(r)==6 and a['completed']==0 and not a['candidate_appliance_gate'],'P3.3 attempt 01 blocked, not qualified')
check(all(x['status']=='ERROR' and 'Unable to extrapolate output values' in x['message'] for x in r),'P3.3 common configuration defect preserved')
check('8/8 standalone assertion groups passed' in (attempt/'console.txt').read_text(),'P3.3 standalone controller assertions reported by host')
attempt=R/'P3.3'/'attempt_02'
a=json.loads((attempt/'summary.json').read_text())
with (attempt/'cases.csv').open() as f:r=list(csv.DictReader(f))
check(a['completed']==len(r)==6 and a['pass_count']==sum(x['status']=='PASS' for x in r)==5 and sum(x['status']=='REFERENCE' for x in r)==1,'P3.3 corrected campaign five passes plus reference')
check(a['warm_sink_comparison_screen'] and a['refinement_screen'] and a['candidate_appliance_gate'],'P3.3 aggregate original screens')
ind=json.loads((attempt/'independent_audit.json').read_text())
check(ind['trace_rows_total']==199111 and math.isclose(ind['warm_sink_error_reduction_fraction'],a['warm_sink_error_reduction_fraction'],abs_tol=1e-10) and math.isclose(ind['refinement_SH_K'],a['refinement_SH_K'],abs_tol=1e-9) and math.isclose(ind['refinement_capacity_W'],a['refinement_capacity_W'],abs_tol=1e-8),'P3.3 independent trace audit agrees')
print('P3: closed within tested hot-running simulation scope; no hardware validation or physical shutdown claim.')
