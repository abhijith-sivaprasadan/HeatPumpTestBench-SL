from pathlib import Path
import csv,io,zipfile,json,math
p=Path(__file__).parent/'evidence/P23E'
with zipfile.ZipFile(p/'host_archive.zip') as z:
    assert z.testzip() is None
    get=lambda n:z.read(next(x for x in z.namelist() if x.endswith('/'+n))).decode()
    rows=list(csv.DictReader(io.StringIO(get('rating.csv'))))
    conv=list(csv.DictReader(io.StringIO(get('convergence.csv'))))
    neg=list(csv.DictReader(io.StringIO(get('negative_tests.csv'))))
    summary=json.loads(get('summary.json'))
py={(x['case_id'],x['resolution']):x for x in csv.DictReader((p/'python_rating.csv').open())}
cases={x['case_id']:x for x in csv.DictReader((p/'cases.csv').open())}
assert len(rows)==len(py)==102 and len(cases)==34 and len(conv)==34 and len(neg)==3
assert len({(x['case_id'],x['resolution']) for x in rows})==102
maxdQ=0;minpin=1e6;maxbalance=0
for x in rows:
    y=py[x['case_id'],x['resolution']];c=cases[x['case_id']]
    f=lambda k:float(x[k])
    assert x['status']=='OK' and x['python_agreement']==x['physical']==x['benchmark']=='1'
    assert f('pinch_K')>=.5 and abs(f('balance_W'))<1e-6 and abs(f('UA_WK')/float(c['ua'])-1)<1e-8
    assert abs(f('Q_W')-float(y['Q_W']))<.05
    for k in ('Tr_K','Tw_K','pinch_K'):assert abs(f(k)-float(y[k]))<.005
    if x['resolution']=='1600':
        assert abs(f('Q_W')/float(c['Q_ref'])-1)<.001
        assert abs(f('Tr_K')-float(c['Tr_ref']))<.05 and abs(f('Tw_K')-float(c['Tw_ref']))<.05
    maxdQ=max(maxdQ,abs(f('Q_W')-float(y['Q_W'])))
    minpin=min(minpin,f('pinch_K'));maxbalance=max(maxbalance,abs(f('balance_W')))
assert all(x['converged']=='1' for x in conv) and all(x['rejected']=='1' for x in neg) and summary['steady_rating_gate']
print('PASS: 102 ratings, 34 fine cases, 34 convergence checks, 3 negative tests')
print('max MATLAB-Python duty difference W:',maxdQ,'min approach K:',minpin,'max |energy residual| W:',maxbalance)
