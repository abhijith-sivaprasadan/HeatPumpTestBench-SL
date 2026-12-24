# HeatPumpTestBench-SL | Results atlas

**15 reproducible figures across P1–P5.** The plots document the actual executed simulation campaigns and analytical/numerical benchmarks already archived in this repository. They are not measurements of a Bosch or other commercial appliance. Negative results are retained. The native model is synthetic, nominally 8 kW, hot-running and water-to-water; the P2.1 idealized air-to-water benchmark is a separate model.

## P1 — Thermal model verification

### 1. Normal and invalid-sensor response
![Temperature and power traces](figures/01_p1_thermal_response.png)

Actual host Simulink output for normal operation and an invalid sensor at 300 s. The reduced-order model responds by disabling heating; this is not evidence of shutdown of a physical compressor. Source: [P1 traces](../P1/evidence/p1).

### 2. Temporal convergence
![Analytical continuum comparison](figures/02_p1_convergence.png)

The smooth constant-heating test approaches the analytical continuum reference with first-order accuracy, as expected from the discrete update. It does not establish convergence across switching events. Source: [continuum data](../P1/evidence/p1/continuum.csv).

## P2 — Thermodynamics and component qualification

### 3. Pressure–enthalpy and temperature–entropy state diagrams
![Nominal refrigerant state points](figures/03_p2_cycle_state_diagrams.png)

Four nominal idealized R134a states: 1 suction, 2 discharge, 3 condenser outlet, 4 evaporator inlet. Straight connections aid interpretation and do not resolve process trajectories or draw a saturation dome. Source: [state table](../P2/2.1/results/nominal_states.csv).

### 4. Refrigerant and temperature-lift sensitivity
![Heating COP sensitivity maps](figures/04_p2_cop_envelope.png)

Idealized COP including assumed 150 W auxiliary load, prescribed 8 kW duty and compressor isentropic efficiency 0.70. This subset of the property envelope is illustrative of temperature-lift effects, not a refrigerant recommendation or measured rating. Source: [envelope](../P2/2.1/results/envelope.csv).

### 5. Compressor regularization sensitivity
![Reversal smoothing refinement](figures/05_p2_compressor_refinement.png)

Nine cases repeated at four smoothing levels; grey traces are individual absolute temperature errors versus the target state, red denotes worst case. The original coarse setting gave 6/9 passes; finer levels yielded 9/9. Refinement is a numerical correction within positive flow, not compressor-map validation. Sources: [selected 57-run evidence](../evidence/derived/compressor_sensitivity.csv), [reference targets](../P2/2.2/reference/native_target_cases.csv).

### 6. Heat exchanger rating and pinch sensitivity
![Rating convergence and water flow sensitivity](figures/06_p2_hx_rating.png)

Separate fixed-pressure Python rating, comparing duty with the 1600-level reference and minimum local approach in the reference flow sweep. The dashed 0.05% refinement gate applies to medium-versus-fine comparison. Only solved sweep points are displayed. Native heat-exchanger model-form discrepancy remains open. Sources: [rating](../P2/2.3e/evidence/python_rating.csv), [water flow sweep](../P2/2.3e/reference/water_flow_sweep.csv).

### 7. Expansion restriction reference agreement
![Restriction mass flow validation against reference](figures/07_p2_valve_reference.png)

Native mass flow and signed discrepancy against the Bernoulli reference across 22 forward-flow runs. Scope is the synthetic restriction, not a manufacturer's valve calibration. Source: [qualification data](../P2/2.5a/evidence/P24C/qualification.csv).

### 8. Modeled inventory redistribution and consistency
![Refrigerant inventory mass audit](figures/08_p2_mass_consistency.png)

Peak inventory changes in modeled condenser and evaporator, and residual between integrated ports and internal mass. Redistribution is not measured refrigerant charge; independent stored-energy closure remains open. Source: [storage audit](../P2/2.6b/audit/storage_audit.csv).

## P3 — Control and limits

### 9. Inner-loop superheat control
![Superheat feedback comparison](figures/09_p3_superheat_feedback.png)

Feedforward-only gain-loss hold-window MAE 4.612 K versus 0.0150 K with feedback; tightened solver gives 0.0152 K. Red identifies the failed combined control screen. The feedforward-only case did not fail the minimum-superheat screen. Source: [six native cases](../evidence/host/P3.1/cases.csv).

### 10. Off-design boundary flags
![Boundary cases](figures/10_p3_boundary_flags.png)

Six of nine scoped screens passed. Reduced evaporator flow fell below the 3 K screen; cold-source and combined-boundary cases exhibited wet inlet warnings. These are retained limitations, not removed failures. Source: [boundary cases](../evidence/host/P3.2d/cases.csv).

## P4 — Requirements-based control testing

### 11. Capacity control versus open-loop comparator
![Warm sink feedback test](figures/11_p4_capacity_comparator.png)

Executed 1-second sampled traces under a warmer sink condition, demonstrating the feedback correction in this virtual plant. Both plotted traces retain the original input trajectory. Sources: [feedback](../evidence/host/P4/A03__warm_sink_feedback_sampled_1s.csv), [open loop](../evidence/host/P4/A03__warm_sink_open_loop_sampled_1s.csv).

### 12. Outlet temperature tracking and unreachable demand
![Temperature tracking and actuator saturation](figures/12_p4_temperature_saturation.png)

Compare a reachable outlet-temperature reference with an unreachable capacity reference, where the minimum 2700 rpm restriction prevents further capacity reduction. Sources: [temperature](../evidence/host/P4/A02__temperature_nominal_sampled_1s.csv), [capacity](../evidence/host/P4/A04__capacity_unreachable_sampled_1s.csv).

## P5 — Fault injection and coverage

### 13. Native low-flow signal injection
![Native fault response](figures/13_p5_native_fault_response.png)

Signal override at 180 s (not an actual water-flow reduction). The supervisory heating permit drops and the hot-running compressor derates to a positive speed. This is not a physical stop. Sources: [reference](../evidence/derived/nominal_reference_native_sampled_1s.csv), [fault](../evidence/derived/low_flow_signal_native_sampled_1s.csv).

### 14. Known supervisory limitations
![Stuck sensor and precheck limitations](figures/14_p5_known_limitations.png)

A one-tick permit exposure when superheat is low at precheck completion and a stuck-normal sensor that remains undetected without an external invalidity flag. The structural cases characterize known limitations rather than establishing safe behavior. Sources: [precheck](../evidence/host/P5/attempt_02/precheck_low_SH_entry_trace.csv), [stuck normal](../evidence/host/P5/attempt_02/stuck_normal_flow_trace.csv), [externally flagged](../evidence/host/P5/attempt_02/stuck_flagged_flow_trace.csv).

### 15. Raw structural coverage
![Coverage counts and denominators](figures/15_p5_coverage.png)

Supervisor decisions 33/33, conditions 44/58, MC/DC 15/29; classifier MC/DC 5/5. Baseline and augmented raw counts agree. Priority-masked objectives have been explained but not excluded from the denominator. Source: [coverage counts](../evidence/host/P5/attempt_02/coverage_counts.csv).

## Reproduce

From repository root, using Python 3 and installed NumPy, pandas and Matplotlib:

```sh
python -m pip install numpy pandas matplotlib
python tools/plot_results_atlas.py
python tools/audit_release.py
```

All figures use checked-in data, not generated demonstration trajectories. Three additional public derivative tables preserve selected columns of the original host evidence; their archive/member hashes and selection rules are documented in [plot derivations](../evidence/derived/plot_derivations.json). The two P5 1-second traces are last-logged-sample selections, not interpolated values; use full host archives for event timing assertions. Full independent qualification evidence and limitations are in the [technical closeout](TECHNICAL_REPORT.md) and [release audit](RELEASE_AUDIT.md). Figure regeneration does not rerun MATLAB.

## P6 — Executed native operating envelope

[Complete P6 results, diagnostics and all 15 additional figures](../evidence/host/P6/README.md). 42 completed runs, 24 PASS and 18 FLAGGED; all 927,810 trace rows independently audited.

![Discrete feasibility map](../evidence/host/P6/derived_figures/feasibility.png)

![Nominal speed sweep](../evidence/host/P6/derived_figures/nominal_speed.png)

![Initial physical-screen crossings](../evidence/host/P6/derived_figures/initialization.png)

All early crossings precede speed sweep; no continuous envelope or hardware qualification claim. The 12 original host figures are kept separately.

## P7 — Initialization and valve sensitivity

![P7 factorial physical screens](../evidence/host/P7/factorial_audit.png)

![P7 low-flow transient](../evidence/host/P7/full/figures/lowflow_transient.png)

[Full P7 closeout and ten original plots](../evidence/host/P7/README.md).

## P8 pilot — local mass diagnostic

![Signed local mass residual](../evidence/host/P8/pilot_01/local_mass_residual.png)

[Audit and limitations](../evidence/host/P8/pilot_01/README.md).

## P8 refinement — local mass residual sensitivity

![Mass residual comparison](../evidence/host/P8/refinement_01/mass_refinement.png)

[Audit and limitations](../evidence/host/P8/refinement_01/README.md). All three refinements FLAGGED; full continuation blocked.

## P8 native mass diagnostic

![Native mass balance and density-slope proxy](../evidence/host/P8/native_mass_01/native_mass_diagnostic.png)

[Audit and limitations](../evidence/host/P8/native_mass_01/README.md).

## P8 derivative candidate

![Candidate versus original](../evidence/host/P8/tl_candidate_01/candidate_comparison.png)

[Audit and limitations](../evidence/host/P8/tl_candidate_01/README.md).

## P8 isolated evaporator — formulation sensitivity

![Mass residual and stored mass response](../evidence/host/P8/tl_isolation_01/isolation_diagnostic.png)

[Audit and limitations](../evidence/host/P8/tl_isolation_01/README.md).
