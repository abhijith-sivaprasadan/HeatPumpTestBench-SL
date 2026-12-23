> **v0.2.1 update:** P1 runtime and independent evidence audit passed on R2024b. See `P1_CLOSURE.md` for current status and reproduction. The older material below is retained as historical context.

# HeatPumpTestBench-SL — P1 qualification candidate (v0.2)

P0 remains in the previous archive. This is a separate, complete successor package. The prior research PDF describes P0; this document supersedes its software status and startup instructions for P1. No MATLAB or Simulink licence/runtime was available on the authoring computer. **P1 is not closed.**

## Windows (recommended for Abhijith)
1. Extract the entire ZIP into a new local directory. Do not mix P0 and P1 files.
2. Launch MATLAB, change Current Folder to the extracted project root, and run `ver`. Save the output if anything is missing. MATLAB and Simulink are required for P1; the later toolboxes are not required here. The MATLAB Function block uses the documented Stateflow EMChart API. Any licence or API error is evidence, not a reason to waive the gate.
3. Run `run('RUN_P1.m')`. Alternatively, use `matlab -batch "run('RUN_P1.m')"` in a terminal in the project root (or `run_p1_windows.ps1` / `run_p1_linux.sh`).
4. Return the automatically generated ZIP under `results/p1_host/` to ChatGPT, even if the run fails. If archiving fails, ZIP the evidence folder manually. The console prints the exact path. Do not modify the results or rerun with looser tolerances. If model is still open after failure, close it before rerunning.
5. Optional independent audit on a Python host: install NumPy (`python -m pip install numpy`); run `python python/p1_verify.py --host-run results/p1_host/<run-directory>`. This requires the unzipped run directory. `python_audit.json` is written into that folder only on success. A synthetic fixture is not a real host run.

## Gates
| Gate | Method | Authoring status |
|---|---|---|
| Reference traces | Frozen P0 golden CSVs; verify 11 cases, 901 time samples × 16 fields each | Python PASS |
| Comparator sensitivity | Exact states and time; tolerance-qualified continuous data; reject NaN/Inf and shape mismatches | Python PASS, MATLAB NOT RUN |
| Analytical thermal model | Exact affine 2-state solution with constant heating; six timestep levels; first-order convergence; 1 s error <0.02 K | Python PASS, MATLAB NOT RUN |
| Installation and licence | `ver`, licence check | BLOCKED here |
| Fresh model compilation | New SLX under a unique run directory; discrete solver; MATLAB Function and delay feedback | NOT RUN |
| MATLAB/Simulink/Python parity | All cases; per-channel error report; exact discharge of functional predicates | NOT RUN |
| Independent host audit | Reassess exported traces and compare continuum results, independently of MATLAB runner | NOT RUN |

P1 closes only when the actual MATLAB/Simulink run evidence and external audit pass. These are implementation and numerical checks, not refrigeration physics calibration or product safety validation. No product-specific test limits are claimed. P2 Simscape Fluids is still pending.

## Changes and numerical results
- Frozen P0 golden traces are separate from regenerated runtime outputs. No reference regeneration is performed by P1 host runner.
- Controller cycling predicate now requires at least two starts to avoid vacuity; reset predicate requires heating before fault. All eight directed tests still pass in Python; three observational cases remain OBSERVED.
- Exact timestamps, commanded states, fault codes, pump and compressor states and elapsed off-time; continuous tolerances: temperature 1e-8 K, mass flow 1e-10 kg/s, powers 1e-6 W, algebraic balance 1e-5 W. These compare implementations of the same model, not measurement uncertainty.
- The analytical solution uses affine coupled energy balances (constant ambient, positive emitter temperature difference, fixed nominal flow, continuous heating); no controller switching. The 900 s analytical endpoint is tank 36.1221799851 °C and room 19.8462746661 °C. For dt=4,2,1,0.5,0.25,0.125 s, maximum endpoint errors are 0.0058037, 0.00289934, 0.00144905, 0.00072437, 0.00036214, 0.00018106 K. Observed orders are 1.00125 through 1.00008. This establishes first-order accuracy for this regime only; event-time convergence remains open.
- Each host attempt gets its own directory, `gates.csv`, `console.log`, generated SLX (if built), CSV traces and per-channel comparison evidence; failures return a nonzero batch status and preserve partial evidence. The model is not silently reused.
- No physical experimental measurements. No simulation results from MATLAB or Simulink have been manufactured.

## Documentation relied on
- MathWorks, Stateflow.EMChart: https://www.mathworks.com/help/simulink/slref/stateflow.emchart.html
- MathWorks, Configure MATLAB Function Blocks Programmatically: https://www.mathworks.com/help/simulink/ug/configure-matlab-function-blocks-programmatically.html
- MathWorks, SimulationInput.setVariable: https://www.mathworks.com/help/simulink/slref/simulink.simulationinput.setvariable.html

Prior P0 scripts remain available but are not the P1 qualification entry point. Use RUN_P1.m instead of RUN_ME.m for qualification.
