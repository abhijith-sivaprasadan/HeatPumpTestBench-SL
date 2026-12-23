"""Small synthetic unit fixtures for arithmetic only; not plant evidence."""
from types import SimpleNamespace
import unittest
import numpy as np,pandas as pd
from audit_p7 import extra,plancheck,ROOT
class AuditMath(unittest.TestCase):
    def fixture(self):
        t=np.arange(321.);g=np.interp(t,[0,10,60,320],[.96,.96,1,1])
        T=pd.DataFrame(dict(t=t,area_command=np.full(t.shape,1.6e-6),area_applied=1.6e-6*g,gain_expected=g,cond_mass_kg=np.full(t.shape,.177),evap_mass_kg=np.full(t.shape,.031),CTo=np.full(t.shape,308.150289682078),ETo=np.full(t.shape,278.172200939969)))
        d=SimpleNamespace(stop_s=320,gain_initial=.96,water_init=1,sink_delta_K=0,source_delta_K=-2,cond_flow_factor=1,evap_flow_factor=1)
        return T,d
    def test_nominal_arithmetic(self):
        T,d=self.fixture();r=extra(T,d);self.assertTrue(r['gain_ok'] and r['inventory_consistent'] and r['water_target_ok'])
    def test_wrong_gain(self):
        T,d=self.fixture();T.loc[5,'area_applied']*=1.02;self.assertFalse(extra(T,d)['gain_ok'])
    def test_mass_drift(self):
        T,d=self.fixture();T.loc[5,'cond_mass_kg']+=.0001;self.assertFalse(extra(T,d)['inventory_consistent'])
    def test_unrealized_water_target(self):
        T,d=self.fixture();T.loc[0,'ETo']+=1;self.assertFalse(extra(T,d)['water_target_ok'])
    def test_plan(self):
        plancheck(pd.read_csv(ROOT/'plan.csv',keep_default_na=False))
if __name__=='__main__':unittest.main()
