# P8 refinement 01 — numerical sensitivity, negative result

R2024b Update 9, three fixed nominal repetitions of the original pilot model (no new topology). All 139,850 merged trace rows independently audited; all three P6-style physical screens PASS, all three P8 outcomes FLAGGED; all other P8 screens pass. The original 1 mg local mass gate remains unchanged. This completed refinement experiment is not a completed P8 campaign.

| RelTol / max step | condenser ref (mg) | evaporator ref (mg) | condenser water (mg) | evaporator water (mg) |
|---|---:|---:|---:|---:|
| 1e-6 / 0.05 s | 0.485 | 0.485 | 1.157 | 4.561 |
| 1e-8 / 0.05 s | 0.0485 | 0.0485 | 1.2193 | 4.5464 |
| 1e-6 / 0.01 s | 0.2380 | 0.2380 | 1.2052 | 4.5505 |
| 1e-8 / 0.01 s | 0.0294 | 0.0294 | 1.2202 | 4.5462 |

![Local mass resolution study](mass_refinement.png)

Mean delivered condenser capacity was 7684.929 W and shaft COP 5.33336 (not electrical appliance COP) in all three refined cases. Refrigerant residual decreases, but both water residuals persist; the evaporator water residual changes by only 0.33% from original to tightest repeat. In the tightest repeat, evaporator water mass changes by -1.516 mg, while integrated net port mass flux is -6.062 mg; signed residual +4.546 mg. Approximately 4.35 mg accumulates between 160 s and 210 s around the scheduled speed change. It is not evidence of physical refrigerant leakage. Neither solver refinement nor extended nominal hold removes this offset.

The residual is calculated from exported mass and integrated port mass rates, not an independently measured mass. Native log duplicate-time handling, port flow semantics, component conservation equations and numerical details of the thermal-liquid volume remain unresolved. Do not infer model-form defect from this test alone.

**Disposition:** P8 remains blocked at nominal anchor. Do not run full continuation or loosen the limit. Next useful diagnostic, if pursued: use retained raw MATs to compare each volume's native time axes, duplicate-time handling and mass-flow integration; audit thermal-liquid component equations and the precise mass variable definition; only if necessary run an isolated thermal-liquid volume with a prescribed flow/temperature transient and an independent integrated mass-flow state. Test on unchanged locked criterion before unlocking nominal equivalence, checkpoint or disturbance ramp. Do not assume a valid correction until demonstrated.

[Case summaries](cases.csv), [independent audit](independent_audit.json), [volume summary](volume_summary.csv), [integer-second residual trace](mass_diagnostic_1s.csv), [plan](plan.csv). The residual CSV/figure use the original trace integration at all merged timestamps before interpolation to integer seconds. Reproduce via P8/python/plot_refinement.py with the separately retained original and refinement raw archives. Original archive and member hashes identify inputs; raw MATs, traces, SLX and console remain in the uploaded archive, not published in the public repository.
