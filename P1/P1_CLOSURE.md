# HeatPumpTestBench-SL v0.2.1 — P1 qualification closure

**Status: PASS — reduced-order implementation qualification.** Host execution on Windows 11 / MATLAB and Simulink R2024b Update 9, 22 December 2026; independently audited exported data in Python. This supersedes P0/P1 candidate status in the earlier report and startup documents. No physical or product qualification is claimed.

## Evidence and acceptance criteria

- All seven host gate records PASS: comparator, MATLAB reference, continuum, Simulink licence, compilation, Simulink equivalence, overall.
- 11 cases, 901 time samples each, 16 channels including time, three implementation pairs: 475,728 scalar comparisons across the exported traces. All within predeclared tolerances; host MATLAB and Simulink exported values are exactly equal across all cases. These are pairwise comparisons of the same model, not independent physics validation.
- Eight directed functional predicates pass in Python, MATLAB, and Simulink; bias, stuck sensor and cold ambient remain OBSERVED, not fault-detection successes.
- Independent portable comparator negative tests pass. All 33 host comparison-detail tables have correct channel inventory and declared tolerances, no failed flags.
- Native SLX is an intact ZIP-based model, R2024b metadata; structural XML inspection verifies all five expected blocks, five expected connections, state delay feedback, fixed discrete solver, held final scenario input, and MATLAB Function wrapper calling hp_step. The audit did not execute SLX in the authoring environment; it verifies the host-created artifact and exported results.

### Largest exported numerical discrepancies across the 11 cases

| Quantity | Simulink–MATLAB | MATLAB/Simulink–Python | Predeclared absolute tolerance |
|---|---:|---:|---:|
| Time, modes, faults, commands, off-time | 0 | 0 | 0 |
| Temperature (K) | 0 | 4.974e-14 | 1e-8 |
| Mass flow (kg/s) | 0 | 0 | 1e-10 |
| Power channels (W), excluding balance | 0 | 5.003e-12 | 1e-6 |
| Energy-balance residual (W) | 0 | 4.964e-24 | 1e-5 |

The tiny Python/host CSV discrepancies are consistent with numeric serialization. They are reported from independently parsed exported files, not inferred from the host comparison flags. The host tables compare in-memory arrays and may report zero where serialization differs.

### Analytical continuum check

Fixed heating, positive emitter temperature difference, constant nominal flow and fixed ambient. Exact endpoint tank 36.1221799851 °C, room 19.8462746661 °C; 1 s maximum endpoint error 0.0014490471 K; observed first-order convergence over six timestep levels. The MATLAB convergence output agrees with Python within the prescribed audit tolerance. No switched-event convergence, real compressor map accuracy or physical measurements have been established.

## Corrections

1. Licence detection used `exist('new_system','file')`, which returned 0 for the built-in function; actual licence test and checkout passed. Changed gate to actual `load_system('simulink')` with a failure-preserving catch.
2. From Workspace had interpolation disabled and default extrapolation. Changed `OutputAfterFinalValue` to `Holding final value` while preserving `Interpolate=off`. No change to numerical dynamics, test predicates or tolerances. The archived source incorporates the two documented host fixes; the actual edited host source files were not in the received evidence archive, so this is a source reconstruction of those fixes, not a byte-for-byte host source snapshot.

## Reproduction

- Extract entire package. For the public repository, run `python python/restore_golden.py` from P1 first (NumPy required; exact original fixture SHA-256 checked). On MATLAB host, set Current Folder to root and run `run('RUN_P1.m')` to generate and qualify a fresh model. The two fixes are already applied. New runs go to `results/p1_host/`.
- To inspect the exact qualified host model rather than regenerate, run `addpath(fullfile(pwd,'matlab')); open_system(fullfile(pwd,'evidence','p1','HeatPump_L0_P1.slx'));` from the root. Close it before starting a fresh run.
- Portable audit: `python -m pip install numpy`; then `python python/p1_verify.py --host-run evidence/p1` and `python python/p1_archive_audit.py evidence/p1`.
- `evidence/p1/python_audit.json` and `pairwise_audit.json` record the independent checks. `evidence/P1_PROVENANCE.md` records the original archive hash and private metadata handling. `SHA256SUMS` records release files. The original host archive remains separately saved.

## Next: P2 scope

Build and verify a thermodynamic vapour-compression cycle and then a native Simscape Fluids model of refrigerant and water networks. Start with a documented reference example and qualified properties, compare state points, energy balance, mass balance, COP and hydraulic pressure drops, then integrate supervisory control. Calibrate with independent data only when available. Do not equate P1 implementation consistency with P2 physics validity. Future formal Simulink Test, Stateflow integration, coverage/fault campaigns and physical validation remain distinct steps.
