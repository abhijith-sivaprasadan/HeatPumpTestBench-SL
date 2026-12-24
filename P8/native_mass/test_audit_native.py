import unittest
import numpy as np
from audit_native import native,balance
class Test(unittest.TestCase):
    def test_constant(self):
        r,_=balance(native([0,2],[1,1]),native([0,2],[1,1]),native([0,2],[-1,-1]))
        self.assertTrue(r['event_candidate_pass'])
    def test_event(self):
        # A step at t=1: pre/post differ. Piecewise linear mass exactly balances flux.
        r,_=balance(native([0,1,2],[1,1,2]),native([0,1,1,2],[0,0,1,1]),native([0,2],[0,0]))
        self.assertAlmostEqual(r['event_peak_kg'],0);self.assertAlmostEqual(r['legacy_end_kg'],-.5)
    def test_real_defect(self):
        r,_=balance(native([0,2],[1,1]),native([0,2],[1e-5,1e-5]),native([0,2],[0,0]))
        self.assertFalse(r['event_candidate_pass'])
    def test_interior_peak(self):
        r,_=balance(native([0,1],[1,1]),native([0,1],[1,-1]),native([0,1],[0,0]))
        self.assertAlmostEqual(r['event_peak_kg'],.25)
    def test_distinct_grids(self):
        r,_=balance(native([0,1,2],[1,1.5,2]),native([0,2],[.5,.5]),native([0,.5,2],[0,0,0]))
        self.assertTrue(r['event_candidate_pass'])
if __name__=='__main__':unittest.main()
