import sys,unittest,dataclasses
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
from cycle import Case,solve,clapeyron
class Cycle(unittest.TestCase):
 def test_balance(self):
  x=solve(Case());self.assertAlmostEqual(x['energy_residual_W'],0,places=8);self.assertAlmostEqual(x['states'][2]['h_J_kg'],x['states'][3]['h_J_kg']);self.assertGreater(x['COP_cycle'],x['COP_with_aux'])
 def test_nominal_topology(self):
  x=solve(Case());a,b,c,d=x['states'];self.assertEqual(a['p_Pa'],d['p_Pa']);self.assertEqual(b['p_Pa'],c['p_Pa']);self.assertGreater(b['p_Pa'],a['p_Pa']);self.assertTrue(0<d['quality']<1)
 def test_sensitivity(self):
  base=Case();n=solve(base)['COP_cycle'];self.assertLess(solve(dataclasses.replace(base,supply_C=45))['COP_cycle'],n);self.assertLess(solve(dataclasses.replace(base,ambient_C=-7))['COP_cycle'],n);self.assertGreater(solve(dataclasses.replace(base,eta_is=.8))['COP_cycle'],n)
 def test_ideal_compression(self):
  x=solve(Case(eta_is=1));self.assertAlmostEqual(x['states'][0]['s_J_kgK'],x['states'][1]['s_J_kgK'],places=6)
 def test_reject(self):
  for c in [Case(eta_is=0),Case(eta_is=1.1),Case(supply_C=200),Case(ambient_C=70),Case(aux_W=-1),Case(heat_W=float('nan'))]:
   with self.subTest(c=c),self.assertRaises(ValueError):solve(c)
 def test_clapeyron(self):
  for f in ('R134a','R290','R32'):
   with self.subTest(fluid=f):self.assertLess(clapeyron(f,20)['relative_error'],1e-5)
if __name__=='__main__':unittest.main()
