import csv, tempfile, unittest, sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
from property_audit import audit,ROOT,COLS
class PropertyAudit(unittest.TestCase):
 def setUp(self):
  self.source=ROOT/'evidence/P2_R134a_MATLAB_Properties.csv'
 def test_actual_evidence(self):
  rows,s=audit(self.source);self.assertEqual(s['passed'],6);self.assertEqual(len(rows),6)
 def test_corrupted_value_detected(self):
  with self.source.open() as f: rows=list(csv.DictReader(f))
  rows[2]['T_liq_K']=str(float(rows[2]['T_liq_K'])+2)
  with tempfile.TemporaryDirectory() as d:
   p=Path(d)/'bad.csv'
   with p.open('w',newline='') as f:w=csv.DictWriter(f,fieldnames=COLS);w.writeheader();w.writerows(rows)
   result,s=audit(p);self.assertEqual(s['passed'],5);self.assertEqual(result[2]['status'],'FAIL')
 def test_missing_row_rejected(self):
  lines=self.source.read_text().splitlines()
  with tempfile.TemporaryDirectory() as d:
   p=Path(d)/'bad.csv';p.write_text('\n'.join(lines[:-1]))
   with self.assertRaises(AssertionError):audit(p)
if __name__=='__main__':unittest.main()
