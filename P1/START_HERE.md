> **v0.2.1 update:** P1 runtime and independent evidence audit passed on R2024b. See `P1_CLOSURE.md` for current status and reproduction. The older material below is retained as historical context.

# HeatPumpTestBench-SL — v0.1 starter package
**Status: local Python reference executed; MATLAB/Simulink not installed on authoring host.** This is an independent generic appliance project, not Bosch software/geometry or an actual heat pump qualification. No SLX binary is fabricated; MATLAB scripts generate real models on a licensed host. L1/L2 physics, integration of Stateflow, formal Test Manager assessments, coverage, field validation and SIL are future work.
## Run
Extract all files together. Open MATLAB and change to this directory. Run:
```matlab
ver
run('RUN_ME.m')
```
Or use run_windows.ps1 / run_linux.sh from a terminal with MATLAB on PATH. The MATLAB reference suite executes before Simulink. If Simulink is licensed, build_l0 generates models/HeatPump_L0.slx (will not overwrite existing model), then run_simulink assesses all cases and compares against the same MATLAB algorithm. This is equivalence, not independent physics validation. If MATLAB scripts fail, preserve error output; model API and version need verification. MATLAB Function uses Stateflow API for block source. Simulation scripts do not attempt to install or activate licences.
## Local portable check
Python 3 + NumPy: python python/reference.py. Optional plot: python python/plot_results.py (Matplotlib). Provided result files are from that script. Regenerate CAD using python cad/generate_cad.py (CadQuery + Matplotlib).
## Next tasks (licensed MATLAB)
The separate build_stateflow_demo.m is an unexecuted standalone statechart starter (not equivalent to hp_step). Call from MATLAB with matlab folder on path; inspect transitions, use a test harness and compare to design requirements before integrating. create_test_manager_draft.m creates an incomplete, nominal smoke test only; do not call it a functional test suite. coverage_nominal.m is an unexecuted nominal-only example. Full workflow in Research_Plan.pdf. No native L1/L2 model is bundled. Build and qualify gradually using MathWorks documented examples and components.
## Source map
hp_params.m is authoritative illustrative config; hp_step.m plant and FSM; hp_scenario.m scenario stimulus; hp_assess.m predicates; hp_simulate.m MATLAB sample loop. Python reference mirrors implementation; separate analytical tank check provides limited external arithmetic check. requirements/*.csv and tests/*.csv identify current versus planned claims. CAD is spatial proxy geometry only. data/ holds empty measurement template and source/licence notes.

## P1 update
For Phase 1 qualification use `P1_START_HERE.md` and `RUN_P1.m`. The P0 workflow above is retained for historical reference.
