"""Check frozen nominal candidate; never promote the complete P8 campaign."""
from pathlib import Path
import argparse,json,sys
import pandas as pd
ROOT=Path(__file__).resolve().parent
sys.path.insert(0,str(ROOT/'python' if (ROOT/'python').is_dir() else ROOT.parent/'python'))
from audit_p8 import audit
def verify(folder):
    sm=json.loads((folder/'summary.json').read_text());assert sm['tl_candidate'] and sm['refinement_only']
    contract=json.loads((folder/'property_contract.json').read_text())
    assert contract['source_sha256']=='dcec1976eb7f487ef9fa2ad1fc7e207429d70ac4d3165439d328fa46cccd1aa8'
    for b in ('CWater','EWater'):
        c=contract[b]
        assert c['before']=='foundation.enum.rho_parameterization_2D.rho_beta_alpha' and c['after']=='foundation.enum.rho_parameterization_2D.rho_table' and c['density_identical'] and c['other_properties_unchanged']
    A=audit(folder);before=pd.read_csv(ROOT/'baseline_cases.csv').set_index('case_id');after=pd.read_csv(folder/'cases.csv').set_index('case_id')
    rows=[]
    for k in after.index:
        b=before.loc[k];a=after.loc[k]
        row=dict(case_id=k,status=a.status,delta_Qc_W=float(abs(a.mean_Qc_W-b.mean_Qc_W)),delta_min_SH_K=float(abs(a.min_SH_K-b.min_SH_K)),delta_min_SC_K=float(abs(a.min_SC_K-b.min_SC_K)),delta_mean_Tout_K=float(abs(a.mean_Tout_K-b.mean_Tout_K)),delta_shaft_W=float(abs(a.mean_shaft_W-b.mean_shaft_W)))
        row['physical_equivalence']=bool(row['delta_Qc_W']<=20 and row['delta_min_SH_K']<=.2 and row['delta_min_SC_K']<=.2 and row['delta_mean_Tout_K']<=.2 and row['delta_shaft_W']<=20)
        rows.append(row)
    ok=A['complete'] and A['counts']=={'PASS':3} and len(rows)==3 and all(r['physical_equivalence'] for r in rows)
    return dict(nominal_candidate_qualified=ok,full_p8_qualified=False,comparisons=rows,original_gate_audit=A)
if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('folder',type=Path);a=p.parse_args()
    result=verify(a.folder);(a.folder/'candidate_audit.json').write_text(json.dumps(result,indent=2)+'\n');print(json.dumps(result,indent=2))
