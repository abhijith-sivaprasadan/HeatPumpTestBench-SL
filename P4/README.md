# P4 — Requirements-linked automated Simulink Test campaign
Status: host executed and independently audited; milestone closed within the defined MIL scope. See [results](../evidence/host/P4/README.md). P3 remains frozen.

## Run on your MATLAB R2024b host

From a clean checkout:
```matlab
bdclose('all') % save your own unsaved work before doing this
cd('P4')
run('RUN_P4.m')
```

Requirements: MATLAB, Simulink, Stateflow, Simscape, Simscape Fluids, Simulink Test, report generation support installed/licensed. No Requirements Toolbox dependency: requirement IDs are mapped in CSV and case names, not claimed as native Requirements Toolbox links.

The runner creates a unique results directory, builds a standalone supervisor test bench from the frozen source, and copies the actual P3.3 generated appliance model from the repository. It configures native simulations exactly as P3.3; internal Simscape logging is disabled to keep evidence smaller, but the explicit 35 model output signals are logged without decimation. This changes instrumentation, not equations. Model filenames are unique and the runner does not clear unrelated Test Manager results.

## Test structure

| Suite | Count | Assessment |
|---|---:|---|
| Supervisor | 53 | Every 1 s tick, 0–400 s: logged stimulus, mode, permit, pump and fault equal independently specified P3 fixture; no warnings |
| Native appliance | 6 | P3.3 limits and hold-window errors; one comparator is assessed only for physical/digital feasibility and finite errors |
| Checker negative | 1 | Separate test file: wrong expected permit at 150 s must fail, with no simulation warnings and exactly one mismatching row |
| Direct classifier | 1,250 combinations | Separate MATLAB function matrix checks (not 1,250 Test Manager simulations) |

Native sequence: capacity nominal, outlet temperature nominal, +2 K sink open-loop reference, +2 K sink feedback, unreachable low-capacity target (expected saturation), refined nominal. All six must pass their *own* assessments. Across cases, require at least 50% reduction in mean of the two warm-sink errors and refinement differences ≤0.2 K in minimum SH and ≤20 W in final mean capacity. Existing P3.2d three flagged boundary tests are retained, not relabeled or covered by this campaign. No physical shutdown or defrost qualification.

## Evidence bundle

- **P4_Regression.mldatx**, **P4_CheckerNegative.mldatx**: actual Test Manager test definition files.
- Two exported results MLDATX and two HTML report ZIPs.
- Generated models, configuration/criteria callbacks and frozen MAT fixtures. To reload, extract the entire run folder, change to it, add it to MATLAB path, use `sltest.testmanager.load('P4_Regression.mldatx')` then `sltest.testmanager.view`. Re-executing in that folder overwrites its CSV outputs; use a copy or run RUN_P4 for new immutable evidence.
- Test plan, per-case trace/metrics, native aggregate metrics, actual outcomes, traceability CSV, direct classifier matrix and summary JSON.
- Negative test is intentionally isolated so the qualification suite is not reported as failed because of a checker self-test.
- Return the ZIP printed in MATLAB. Independent numerical audit from the repository root: `python tools/audit_p4.py PATH_TO_P4_RUN.zip` (NumPy 2.x and pandas). Do not send only screenshots or summary; independent audit requires full traces. Generated bundles can contain machine paths in MATLAB artifacts; do not publish them without review.

## Gate

59/59 test-specific Test Manager passes with exact case names, all 59 trace/metrics pairs, 1,250/1,250 classifier checks, intentional negative fails for the expected reason, native comparative/refinement checks, both definition files, results exports and reports. Summary is a *candidate* gate until the exported trace and diagnostics are independently reviewed. A build/assessment/export error is not silently converted to pass. Execution on the author’s MATLAB host completed successfully; the full returned evidence was independently audited outside MATLAB.

P5 will use the same test fixtures for structural coverage objectives, exclusions and targeted missing decision/MC/DC combinations, not simply increase a percentage.

API references: [CustomCriteria](https://www.mathworks.com/help/sltest/ref/sltest.testmanager.customcriteria-class.html), [TestCase.setProperty](https://www.mathworks.com/help/sltest/ref/sltest.testmanager.testcase.setproperty.html), [test execution order](https://www.mathworks.com/help/sltest/ug/test-execution-order.html), [exportResults](https://www.mathworks.com/help/sltest/ref/sltest.testmanager.exportresults.html), [report](https://www.mathworks.com/help/sltest/ref/sltest.testmanager.report.html).
