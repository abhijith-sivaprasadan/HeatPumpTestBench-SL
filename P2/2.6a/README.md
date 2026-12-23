# P2.6a — Transient port accounting and native storage evidence
Run `run('RUN_P26A.m')` from this extracted folder in MATLAB R2024b after saving and closing all previous heat-pump models. Upload the printed results ZIP even if errors occur.

## Evidence and why this stage exists
P2.5b completed 4/4 runs, nominal 7994.289 W, global steady imbalance -0.034752 W, q-refinement max relative change 5.33115e-7, solver refinement 1.13794e-13. This is nominal feasibility only. The original host ZIP (including .slx, .mat, CSVs) is archived intact in evidence. The new experiment reuses the actual successful host model rather than building components again.

## Prospective experiment
Five separate 120 s simulations from identical native nominal initialization: constant 3000 rpm control, 2850 rpm and 3150 rpm targets, and each excited case with tighter integration. Ramp 30–40 s, hold through 70 s, return to nominal by 80 s and observe recovery until 120 s. All physical parameters unchanged, fixed valve area, q_rev=1e-7 Pa. Baseline RelTol 1e-6, MaxStep 0.05 s; tight RelTol 1e-8, MaxStep 0.01 s. AbsTol=RelTol/100. This is a deliberately mild excitation; not a startup, operational envelope, or control test. Failures are retained.

The logged port mass-flow differences integrate to predicted storage changes of condenser and evaporator. For the complete two-HX control volume including water, net external power is Qe+shaft-Qc, and its time integral predicts internal-energy change. The two HX energy-rate expressions include both refrigerant and water fluxes with signed sensor conventions. These are port-integral predictions, not independent storage measurements. No circular use of integrated flow to claim mass conservation. A steady 0.03475 W residual is retained, not subtracted. Internal Simscape log history limit is disabled; the exporter inventories native actual paths and units and saves time series where accessible. Raw simulation output is authoritative. Export failure is recorded separately.

## Qualification plan after this run
Inspect logged mass or segment-density and specific internal energy fields, pressure and thermal-liquid state definitions. The system-level model assumes three equal-volume segments at shared internal pressure (MathWorks, https://www.mathworks.com/help/hydro/ref/systemlevelcondenserevaporator2ptl.html). Reconstruct mass from segment densities and equal volumes if supported; independently sum stored energy using documented model definitions (do not assume mass-weighting if model energy equation differs). Compare against port integrals at both solver settings, preserve signs and include water storage, identify any offset and storage model assumptions before choosing robust tolerance. Total charge is still not externally measured or user specified; no hardware validation. If data not exposed, revise instrumentation rather than declaring a pass.

The exporter uses Simscape logging Node and Series objects and captures possible version-specific access errors. https://www.mathworks.com/help/simscape/ref/simscape.logging.node.html ; https://www.mathworks.com/help/simscape/ref/simscape.logging.series.html

## Deliverables
Source model, P2.5b evidence, deterministic profile, raw MATs, union-native-time port CSVs, internal log inventory and sampled traces, plots, completion flags and absolute refinement differences. MATLAB was not available at package assembly; actual model run and native tree extraction must be confirmed on host.
