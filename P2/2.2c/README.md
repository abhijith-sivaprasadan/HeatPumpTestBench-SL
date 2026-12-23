# P2.2c — Native low-flow temperature discrepancy investigation
Run the included `RUN_P22C.m` from the extracted directory in MATLAB R2024b. The package carries an unmodified copy of the successful native SLX and prior target/qualification CSVs. A fresh copy of the model is used per experiment; the original is not overwritten. Upload the entire printed evidence ZIP. Runtime is longer than P2.2b because there are 57 runs.

## Observations
Host run 43a7c14c: nine successful simulations, six pass the original full gate. Cases 01, 04, 08 fail temperature only. Maximum absolute mass-flow discrepancy 0.222%, shaft/torque discrepancy 0.191%, energy residual 1.50e-11 W and mass residual zero in exported results. Case 01 shows inlet +1.231 K and outlet +2.418 K; case 04 outlet +1.253 K; case 08 inlet +1.072 K. The energy flux/mass ratios differ from reference absolute enthalpy by only tens of J/kg (not a standalone validation because property datum and kinetic conventions can differ). Temperature discrepancies are stronger at low flow. Hypothesis: the default 0.01 Pa dynamic pressure threshold combined with idealized cross-sectional areas changes nodal energy through upwind regularization, even with exact integral conservation. The cause remains unconfirmed until sensitivity results are available.

## Predeclared test matrix (57 independent simulations)
- 36: all nine cases at 0.01, 0.001, 0.0001, 0.00001 Pa q_rev with original solver tolerances and sink 360 K.
- 9: all cases at 0.00001 Pa with relative tolerance 1e-8, absolute tolerance 1e-10, max step 0.01 s.
- 12: the three originally failing cases at default and finest q_rev, each with sink 340 and 380 K rather than 360 K. These are superheated sink boundary conditions in the intended pressure range. Sink temperature should not materially affect upstream readings under forward flow; default-level tests are diagnostic only.
Compressor values, refrigerant, geometry, pressure and RPM inputs, original tolerances, solver choice and evaluation window remain unchanged except as specifically varied above. No temperature corrections or offsets. q_rev is a numerical smoothing parameter, not a physical calibration parameter. The experiment is confined to positive flow; shrinking the smoothing region could make a later dynamic reversing or start/stop simulation fragile. Do not copy the setting into integrated system models without independent checks.

## Gates
- Reproduce default results (same original status, both temperatures within 0.01 K, mass flow and shaft power within 0.01%).
- Finest two q_rev levels agree within 0.1 K for both temperatures and 0.1% for mass flow and shaft power.
- Finest level must meet all original P2.2b checks at both solver settings, and solver refinement agrees within the same stricter convergence limits.
- For the three failing cases, finest level must pass original limits and remain within convergence tolerances when sink boundary temperature is varied.
- All nine cases must pass the above applicable checks; no automatic pass by changing thresholds. Summary is a numerical gate only, requires evidence review. Default-level sink probes need not pass the original temperature criteria.
- Errors retained, not imputed. Raw MATLAB SimulationOutput retained, along with plan, CSVs, plot and diagnostic files.

## Source
MathWorks, How the Solver Calculates Simscape Fluids Block Equations:
https://www.mathworks.com/help/hydro/ug/simscape-fluids-numerical-scheme.html
MathWorks, Two-Phase Fluid Predefined Properties (2P):
https://www.mathworks.com/help/hydro/ref/twophasefluidpredefinedproperties2p.html

This investigation script has not run in MATLAB in the authoring workspace. Native host execution and review are required.
