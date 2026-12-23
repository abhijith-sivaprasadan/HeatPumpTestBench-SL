# P8 pilot 01 — recorded nominal gate failure

MATLAB R2024b: one of four pilot scenarios executed, nominal fixed boundary. All 23,040 trace rows audited independently. P6-style status PASS, P8 FLAGGED; local mass residual alone fails. Controlled topology, checkpoint and cold ramp were not attempted. The runner correctly blocks them.

All original physical, seed and flux checks pass; no warnings. At the locked 1e-6 kg (1 mg) limit, maximum residuals are 0.485 mg (each refrigerant HX volume), 1.157 mg (condenser water), and 4.561 mg (evaporator water). At 240 s residuals are effectively at the final offset and further nominal hold does not remove them. This is a numerical consistency discrepancy, not evidence of refrigerant leakage. Its cause is not established; finer interpolation of the same trace does not resolve it. Test independently tightened tolerance and smaller step, without gate modification.

![Local mass balance residual](local_mass_residual.png)

The signed residual is mass(t)-mass(0)-integral(mdot_A+mdot_B). The derived integer-second CSV uses original logged rows and integrates all original merged timestamps; it is not the full raw trace. The original archive hash and member hashes identify the retained inputs. The raw MAT, full trace, generated SLX and console remain separately held. See [audit](independent_audit.json), [case summary](cases.csv), [build stop](build_error.txt), [refinement plan](../../../../P8/plan_refinement.csv).
