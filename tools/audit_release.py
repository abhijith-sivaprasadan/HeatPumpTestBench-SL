"""Portable release checks. No MATLAB execution. Optional original archives verify SHA-256."""
import argparse,csv,hashlib,json,re,subprocess,sys,zipfile
from pathlib import Path
R=Path(__file__).resolve().parents[1]
def rows(p):
    with (R/p).open() as f:return list(csv.DictReader(f))
def summary(p):return json.loads((R/p).read_text())
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def main():
    a=argparse.ArgumentParser();a.add_argument('--archives',type=Path);args=a.parse_args()
    for f in ('evidence/redactions.json','evidence/inventory_derivatives.json'):
        for d in summary(f):assert sha(R/d['path'])==d['public_sha256'],d['path']
    for d in summary('evidence/derived/plot_derivations.json'):assert sha(R/d['path'])==d['sha256'],d['path']
    models=list(R.rglob('*.slx'))
    for p in models:
        with zipfile.ZipFile(p) as z:assert z.testzip() is None and '[Content_Types].xml' in z.namelist(),p
    for p in R.rglob('*.md'):
        for link in re.findall(r'!?\[[^\]]+\]\(([^ )]+)\)',p.read_text()):
            if not link.startswith(('http','mailto:','#')):assert (p.parent/link.split('#')[0]).exists(),(p,link)
    subprocess.run([sys.executable,str(R/'P1/python/restore_golden.py')],check=True)
    subprocess.run([sys.executable,str(R/'P2/2.3b/static_audit.py')],check=True)
    subprocess.run([sys.executable,str(R/'tools/audit_p3.py')],check=True)
    p1=rows('P1/evidence/p1/gates.csv');assert len(p1)==7 and all(x['status']=='PASS' for x in p1)
    p4=summary('evidence/host/P4/independent_audit.json');assert p4['manager_pass']==59 and p4['manager_criteria_pass']==177 and p4['negative_criteria_fail']==1 and p4['classifier_pass']==1250
    p5=summary('evidence/host/P5/closeout.json');s=rows('evidence/host/P5/attempt_02/cases.csv');n=rows('evidence/host/P5/attempt_01/native_cases.csv')
    assert len(s)==165 and all(x['status']=='PASS' and int(x['mismatch_rows'])==0 and int(x['warnings'])==0 for x in s)
    assert len(n)==7 and all(x['interface_ok']==x['physical_ok']=='1' for x in n)
    assert p5['p5_scoped_gate'] and p5['trace_rows']==213103 and p5['raw_supervisor_mcdc']=='15/29'
    p6=summary('evidence/host/P6/independent_audit.json');p6r=rows('evidence/host/P6/cases.csv')
    assert len(p6r)==42 and p6['trace_rows']==927810 and p6['all_pairs_repeatable'] and p6['nominal_anchor_ok'] and p6['full_matrix_executed']
    assert p6['counts']=={'PASS':24,'FLAGGED':18}
    assert sum(x['status']=='PASS' for x in p6r)==24
    for d in summary('evidence/host/P6/public_hashes.json'):assert sha(R/'evidence/host/P6'/d['path'])==d['sha256'],d['path']
    for kind,n,npass,nflag,nrows in [('pilot',4,1,3,78756),('full',26,3,23,564226)]:
        base='evidence/host/P7/'+kind+'/'
        a=summary(base+'independent_audit.json'); c=rows(base+'cases.csv')
        assert len(c)==n and a['trace_rows']==nrows and a['counts']=={'PASS':npass,'FLAGGED':nflag}
        assert sum(x['status']=='PASS' for x in c)==npass
        assert all(x['gain_ok']==x['inventory_consistent']==x['water_target_ok']=='1' for x in c)
        assert all(x['matched'] for x in a['baseline_comparisons'])
        if kind=='full':assert a['complete'] and len(a['repeat_pairs'])==2 and all(x['repeatable'] for x in a['repeat_pairs'])
    assert len(summary('evidence/host/P7/pilot_comparison.json'))==4 and all(x['all_parsed_values_equal'] for x in summary('evidence/host/P7/pilot_comparison.json'))
    for d in summary('evidence/host/P7/public_hashes.json'):assert sha(R/'evidence/host/P7'/d['path'])==d['sha256'],d['path']
    p8=summary('evidence/host/P8/pilot_01/independent_audit.json')
    assert p8['attempted']==1 and p8['counts']=={'FLAGGED':1} and p8['trace_rows']==23040 and not p8['complete']
    for d in summary('evidence/host/P8/pilot_01/public_hashes.json'):assert sha(R/'evidence/host/P8/pilot_01'/d['path'])==d['sha256'],d['path']
    ref8='evidence/host/P8/refinement_01/'
    r8=summary(ref8+'independent_audit.json'); c8=rows(ref8+'cases.csv')
    assert r8['complete'] and r8['refinement_only'] and r8['counts']=={'FLAGGED':3} and r8['trace_rows']==139850
    assert len(c8)==3 and all(c['p6_status']=='PASS' and c['local_mass_ok']=='0' and float(c['local_mass_residual_kg'])>1e-6 for c in c8)
    for d in summary(ref8+'public_hashes.json'):assert sha(R/ref8/d['path'])==d['sha256'],d['path']
    nat8='evidence/host/P8/native_mass_01/'
    n8=summary(nat8+'native_independent_audit.json')
    assert n8['input_reconstruction_consistent'] and not n8['event_handling_candidate'] and not n8['qualification_promoted']
    assert len(n8['results'])==12 and all(r['legacy_end_matches'] and r['duplicates']==[0,0,0] for r in n8['results'])
    assert sum(r['event_candidate_pass'] for r in n8['results'])==6
    for d in summary(nat8+'public_hashes.json'):assert sha(R/nat8/d['path'])==d['sha256'],d['path']
    tl8='evidence/host/P8/tl_candidate_01/'
    c8=summary(tl8+'candidate_audit.json')
    assert not c8['nominal_candidate_qualified'] and not c8['full_p8_qualified']
    assert c8['original_gate_audit']['counts']=={'FLAGGED':3} and c8['original_gate_audit']['trace_rows']==139693
    assert all(r['physical_equivalence'] for r in c8['comparisons'])
    for d in summary(tl8+'public_hashes.json'):assert sha(R/tl8/d['path'])==d['sha256'],d['path']
    iso8='evidence/host/P8/tl_isolation_01/'
    i8=summary(iso8+'isolation_audit.json')
    assert i8['complete'] and not i8['full_p8_qualified'] and len(i8['results'])==4
    for r in i8['results']:
        passed=r['case_id'].startswith('reference')
        assert r['status']=='COMPLETED' and r['warnings']==0 and r['native_pass']==r['sensor_pass']==passed
        assert abs(r['native_peak_mg']-r['sensor_peak_mg'])<1e-8
        assert (r['native_peak_mg']<=1)==passed
    for d in summary(iso8+'public_hashes.json'):assert sha(R/iso8/d['path'])==d['sha256'],d['path']
    refs=rows('docs/TRACEABILITY.csv')
    assert len(refs)==len({(x['phase'],x['case_id']) for x in refs})
    for x in refs:assert (R/x['evidence']).is_file(),x
    checked=0;missing=[]
    if args.archives:
        for f in (R/'evidence/host').rglob('original_archive.sha256'):
            h,n=f.read_text().strip().split(maxsplit=1);p=args.archives/n
            if p.is_file():assert sha(p)==h,n;checked+=1
            else:missing.append(n)
    print(json.dumps(dict(status='PASS',scope='Public packaging and recorded evidence only; not MATLAB rerun',model_zip_integrity=len(models),redaction_and_inventory_hashes=len(summary('evidence/redactions.json'))+len(summary('evidence/inventory_derivatives.json')),plot_derivative_hashes=len(summary('evidence/derived/plot_derivations.json')),traceability_rows=len(refs),raw_archive_hashes_checked=checked,missing_archives=missing),indent=2))
if __name__=='__main__':main()
