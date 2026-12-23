"""Recompute pairwise discrepancies and inspect native model structure (not simulation)."""
import argparse,csv,hashlib,json,zipfile
from pathlib import Path
import xml.etree.ElementTree as ET
import numpy as np
import reference as r
from p1_verify import check,TOL,GOLD,ROOT

def prop(el,name):
    v=el.find(f"P[@Name='{name}']"); return None if v is None else v.text

def model_check(path):
    with zipfile.ZipFile(path) as z:
        assert z.testzip() is None
        root=ET.fromstring(z.read('simulink/systems/system_root.xml'))
        blocks={b.attrib['Name']:b for b in root.findall('Block')}
        want={'Log':'ToWorkspace','Parameters':'Constant','Scenario':'FromWorkspace','State':'UnitDelay','Step':'SubSystem'}
        assert {k:b.attrib['BlockType'] for k,b in blocks.items()}==want
        expected={'Scenario':{'Interpolate':'off','OutputAfterFinalValue':'Holding final value','VariableName':'hp_u','SampleTime':'hp_p(1)'},'State':{'InitialCondition':'hp_x0','SampleTime':'hp_p(1)'},'Parameters':{'Value':'hp_p'},'Log':{'SaveFormat':'Timeseries','VariableName':'hp_y'},'Step':{'SFBlockType':'MATLAB Function'}}
        for b,props in expected.items():
            for k,v in props.items():assert prop(blocks[b],k)==v,(b,k)
        lines={(prop(l,'Src'),prop(l,'Dst')) for l in root.findall('Line')}
        sid={k:b.attrib['SID'] for k,b in blocks.items()}
        edges=[('Scenario',1,'Step',1),('State',1,'Step',2),('Parameters',1,'Step',3),('Step',1,'State',1),('Step',2,'Log',1)]
        assert lines=={(f'{sid[a]}#out:{b}',f'{sid[c]}#in:{d}') for a,b,c,d in edges}
        cfg=ET.fromstring(z.read('simulink/configSet0.xml')); config={p.attrib.get('Name'):p.text for p in cfg.iter('P')}
        assert config['SolverName']=='FixedStepDiscrete' and config['FixedStep']=='hp_p(1)' and config['StopTime']=='hp_stop'
        chart_files=[n for n in z.namelist() if n.startswith('simulink/stateflow/chart_') and n.endswith('.xml')]; assert len(chart_files)==1
        chart=ET.fromstring(z.read(chart_files[0])); scripts=[p.text for p in chart.iter('P') if p.attrib.get('Name')=='script']; assert len(scripts)==1 and 'hp_step(reshape(x,1,6),reshape(u,1,10),reshape(p,1,18))' in scripts[0]
        meta=ET.fromstring(z.read('metadata/mwcoreProperties.xml')); release=next(e.text for e in meta.iter() if e.tag.endswith('matlabRelease')); assert release=='R2024b'
    return {'release':release,'blocks':list(want),'connections':len(lines),'solver':config['SolverName'],'sha256':hashlib.sha256(path.read_bytes()).hexdigest(),'scope':'SLX XML configuration inspection, not re-execution'}

def audit(host):
    results=[];n_values=0;worst=np.zeros((3,16)); counts={'PASS':0,'OBSERVED':0}
    for case in r.NAMES:
        g=np.loadtxt(GOLD/f'{case}.csv',delimiter=',',skiprows=1)
        m=np.loadtxt(host/f'{case}_matlab.csv',delimiter=',');s=np.loadtxt(host/f'{case}_simulink.csv',delimiter=',')
        pairs=[(m,g),(s,g),(s,m)]; diff=np.array([np.max(abs(a-b),axis=0) for a,b in pairs]);assert all(check(a,b).all() for a,b in pairs),case
        worst=np.maximum(worst,diff);n_values+=g.size*3
        for label in ('matlab_vs_python','simulink_vs_python','simulink_vs_matlab'):
            with (host/f'{case}_{label}.csv').open() as f: rows=list(csv.DictReader(f))
            assert [x['channel'] for x in rows]==r.COLS
            assert np.array_equal([float(x['absolute_tolerance']) for x in rows],TOL)
            assert all(x['pass']=='1' and 0<=float(x['max_absolute_error'])<=float(x['absolute_tolerance']) for x in rows)
        verdict=r.assess(case,g[:,0],g[:,1:])[0]; counts[verdict]+=1
        assert all(r.assess(case,x[:,0],x[:,1:])[0]==verdict for x in (m,s))
        results.append({'case':case,'samples':len(g),'verdict':verdict,'host_csv_exact_match':bool(np.array_equal(m,s))})
    assert counts=={'PASS':8,'OBSERVED':3}
    return {'pairwise_scalar_comparisons':n_values,'cases':results,'max_absolute_errors':[{'channel':c,'tolerance':float(t),'matlab_vs_python':float(a),'simulink_vs_python':float(b),'simulink_vs_matlab':float(d)} for c,t,a,b,d in zip(r.COLS,TOL,*worst)],'model':model_check(host/'HeatPump_L0_P1.slx')}

if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('host',type=Path);a=p.parse_args(); result=audit(a.host); (a.host/'pairwise_audit.json').write_text(json.dumps(result,indent=2));print(json.dumps(result,indent=2))
