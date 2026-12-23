# P7 — Initialization and valve-area intervention diagnostics

**Executed and independently audited.** See [P7 closeout](../evidence/host/P7/README.md): 26/26 full runs, 3 PASS, 23 FLAGGED; pilot reproduced, four P6 controls and two tight repeats matched. Physical recovery remains incomplete. P6 remains closed within its existing characterization scope. All P6 flags remain in the record. P7 does not reset or loosen any original physical screen. This is a fixed-boundary, hot-running native-model experiment, not actual appliance startup, refrigerant charge optimization, hardware validation or safety qualification.

## Question
P6 showed physical crossings in the first 2.5 s, before the 160 s speed change. Can varying the water-side initial target and/or a temporary effective valve area multiplier change those crossings without changing HX ratings, refrigerant initialization targets, controller gains, or final boundary conditions? Negative terminal approach is a proxy, not resolved HX pinch. If flags persist, the test does not distinguish every mechanism (refrigerant state, heat-transfer formulation, charge, control).

## Execution (R2024b Update 9)

From extracted standalone folder (or repo P7), save unrelated models and run:
```matlab
bdclose('all')
run('RUN_P7_PILOT.m')
```
Four simulations: nominal inherited, nominal explicit target (sham/control), cold-source inherited, cold-source explicit target plus temporary -4% valve multiplier. The latter is an intervention, not an expected PASS. Upload the ZIP after completion. If the nominal control or initialization/logging contract cannot be reproduced, stop before running the long matrix.

For full matrix:
```matlab
bdclose('all')
run('RUN_P7.m')
```
26 simulations (approximately 45–75 minutes or longer, host dependent; full Simscape logging increases resource use). The full run is self-contained and repeats the pilot. At least several GB of free disk recommended. Every completed case provides 17-digit CSV traces, initial configuration, summary and plots. Full raw MAT retained for the first case and two tightened repeats; full console retained for all. No external refrigerant package needed.

## Locked design

Four P6 boundary cases; each has the same six-factorial cells (2 initial-target strategies × 3 area multipliers). Final speed target 2850 rpm; initial speed 3000 rpm and existing live supervisor/inner loop unchanged. Fixed temperatures throughout.

| Boundary | Source inlet | Sink inlet | Water flows | P6 comparator finding |
|---|---:|---:|---|---|
| Nominal | 12 °C | 30 °C | 100/100% | PASS |
| Cold | 10 °C | 30 °C | 100/100% | wet-inlet warning, terminal fault |
| Approach | 14 °C | 28 °C | 100/100% | persistent negative evaporator terminal approach |
| Low flow | 12 °C | 30 °C | 90/90% | transient low SH, endpoint recovers |

- **i0:** inherited nominal initialization of each TL volume.
- **i1:** explicitly set HX TL initial pressure to 0.19995 MPa and temperature to estimated water outlet temperature. Condenser target: inlet + (308.150289682078 − 303.15)/condenser flow multiplier; evaporator target: inlet + (280.172200939969 − 285.15)/evaporator flow multiplier. The nominal water temperatures and pressure are taken from earlier executed P2.6b internal-node logs, not chosen to force P7 to pass. The formula is a simple fixed-duty initial-target hypothesis (not a calibrated equilibrium). Pressure/temperature mask keys and units are present in the frozen source SLX. The nominal i1/g100 sham measures the impact of switching from nominal initialization to explicit targets. Verify initial outlet temperatures within 0.2 K as a realization proxy, not a proof of internal full state.
- Gain g96, g100, g104: use existing ValveGain multiplier, 0.96, 1 or 1.04 from 0 to 10 s; linearly return to 1 from 10 to 60 s and remain 1. It is an imposed diagnostic intervention on effective valve area, NOT a new control algorithm or optimal setting. Confirm actual area/command at synchronized integer seconds (1e-5 tolerance). Intermediate merged-time interpolation may smear discrete area steps; do not test asynchronous ratios as if simultaneous events. Preserve the native sensor and digital event schedules.
- Exactly **24** factorial cells (four boundaries × six cells); two tighter repeats preregistered for cold i1/g96 and approach i1/g104, regardless of pass/flag outcome. 320 s each. Base RelTol 1e-6 and MaxStep 0.05 s; tight 1e-8 and 0.01 s, AbsTol = RelTol/100.
- No changes to refrigerant initial targets or HX nominal ratings. Internal two-phase mass logged for both HX volumes, with modeled total span <=1e-6 kg as consistency check. Comparisons requiring matched inventory separately require initial modeled HX mass within 0.1% of the boundary baseline. A change of TL initialization may affect solved refrigerant initial mass; do not presume charge matched. This is modeled inventory of two HX volumes, not a physical charge measurement.

All original P6 screens apply: whole-run SH>=3 K, SC>0, positive terminal approach proxies/flows, pressure and outlet bounds, no warnings; full supervisory schedule, speed limits/rate, boundary realization, final positive power, 30 s hold drift and energy residual. Additionally require gain realization, modeled inventory consistency and water-target realization for P7 PASS. P6-style status is separately preserved. Baseline comparisons against frozen P6 rows require same P6-style classification, capacity within 20 W and minimum SH within 0.2 K; no gate requires that flagged P6 points recover. Tight pairs require same new classification, <=20 W capacity change, <=0.2 K min SH and min evaporator terminal approach change, <=0.1% initial HX mass difference. Contrast effects are descriptive: compare i0/i1 at same gain and g96/g104 against g100 within each initialization/boundary; do not treat deterministic repeats as independent statistical replicates.

## Outputs and audit

Six multi-panel factorial metric plots, four early-transient plots (SH, evaporator terminal approach, actual area, modeled HX mass). Original pass/flag/error and intervention realization kept separate; red X denotes non-PASS, absent data are not invented.

```sh
python -m pip install numpy pandas
python python/test_audit_p7.py
python python/audit_p7.py --check-plan
python python/audit_p7.py PATH_TO_EXTRACTED_RUN_DIRECTORY
```

Preparation: five arithmetic tests passed, including wrong gain, mass drift and unrealized target negative fixtures. Independent P6 arithmetic was re-exercised on four original P6 traces (74,827 trace rows), matching original capacity and minima. These are preparation tests only, not P7 plant results. MATLAB unavailable here; host pilot must confirm exact runtime mask/log contract and source configuration.

## Provenance

Same archived P3.3 public SLX as P6; SHA-256 dcec1976eb7f487ef9fa2ad1fc7e207429d70ac4d3165439d328fa46cccd1aa8. Selected P6 metrics in p6_reference.csv derived from evidence/host/P6/cases.csv SHA-256 8b876adf4f607393c7c9e3fbb273b67f335926543dbd2cf84ab08f75b75cdd99. P2.6b nominal original run 180961bb_9bb5_4f73_b11e_a9facde94416, nominal/internal_traces.csv SHA-256 24982306622fd20518752b609b945d439bf7b0bbe82d96996ae0eb0824f28d17, log_inventory.csv SHA-256 cc84c90ff788bf518c19d0643ab8ed2f537b90ecf02c2cf29bb0438947fc5622; first row columns v0011, v0063 and pressure v0025/v0077 provide target anchors (verified units K and MPa). Frozen source parameter names documented by original XML and MathWorks System-Level Condenser Evaporator (2P-TL) documentation: https://www.mathworks.com/help/hydro/ref/systemlevelcondenserevaporator2ptl.html. No claimed change to physical safety logic or experimental calibration.
