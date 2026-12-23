"""Synthetic arithmetic unit tests only; never count as plant outcomes."""
import unittest
from types import SimpleNamespace
import numpy as np,pandas as pd
from audit_p8 import extra,targets,compare,plancheck,ROOT
class Test(unittest.TestCase):
    def fixture(self):
        d=SimpleNamespace(ramp_start_s=240,ramp_duration_s=90,stop_s=420,sink_delta_K=-2,source_delta_K=2,cond_flow_factor=.9,evap_flow_factor=.9,rpm=2850)
        t=np.arange(421.);T=pd.DataFrame({'t':t,**targets(t,d),'Qc':7600.,'Qe':6100.,'shaft':1500.,'SH':5.,'SC':3.,'pinchE':2.,'pinchC':4.,'rpm':2850.,'p1':317000.,'p2':1008000.,'area_command':1.6e-6,'area_applied':1.6e-6,'T1':281.,'T2':332.,'T3':310.,'T4':275.,'CTo':308.,'ETo':280.})
        for q,m in [('c_ref',.177),('e_ref',.031),('c_water',1.),('e_water',1.)]:
            T[q+'_mass']=m
            for k,v in [('mdot_A',0.),('mdot_B',0.),('Phi_A',0.),('Phi_B',0.),('Q',0.),('u_A',2e5),('u_B',2e5),('T_A',300.),('T_B',300.)]:T[q+'_'+k]=v
        T['cond_mass_kg']=T.c_ref_mass;T['evap_mass_kg']=T.e_ref_mass
        return T,d
    def test_plan(self):plancheck(pd.read_csv(ROOT/'plan.csv',keep_default_na=False))
    def test_positive(self):
        T,d=self.fixture();self.assertTrue(all(v for k,v in extra(T,d).items() if k.endswith('_ok') or k=='flux_consistent'))
    def test_schedule(self):
        T,d=self.fixture();T.loc[260,'CTi']+=1;self.assertFalse(extra(T,d)['boundary_schedule_ok'])
    def test_seed(self):
        T,d=self.fixture();T.loc[230,'c_ref_u_A']+=500;self.assertFalse(extra(T,d)['seed_ok'])
    def test_local_mass(self):
        T,d=self.fixture();T.loc[250,'c_water_mass']+=.001;self.assertFalse(extra(T,d)['local_mass_ok'])
    def test_flux(self):
        T,d=self.fixture();T.loc[250:300,'c_ref_Q']+=100;self.assertFalse(extra(T,d)['flux_consistent'])
    def test_gain(self):
        T,d=self.fixture();T.loc[250,'area_applied']*=1.02;self.assertFalse(extra(T,d)['gain_ok'])
    def test_checkpoint(self):
        T,d=self.fixture();B=T.copy();B.loc[300,'SH']+=.3;self.assertFalse(compare(T,B,240,420)['ok']);self.assertTrue(compare(T,T,240,420)['ok'])
if __name__=='__main__':unittest.main()
