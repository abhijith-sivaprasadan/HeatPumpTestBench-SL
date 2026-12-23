# P4 — Automated appliance tests (executed and closed in MIL scope)
 
Goal: demonstrate end-to-end requirements traceability and automated test execution. Use already available Stateflow regression as baseline.
 
| Test suite | Requirements | Test level | Expected evidence |
|---|---|---|---|
| Supervisor | enable, interlocks, minimum off time, reset, critical priority | standalone MIL | 53-case baseline, exact transitions and faults |
| Safety classifier | invalid signal, threshold, combinations | standalone | 1,250 direct function cases plus integrated scenarios |
| Capacity and temperature | tracking, rate and saturation | native hot-running MIL | P3.3 cases, metrics and plots |
| Fault interface | invalid data, flow loss, overtemperature, pressure, low SH | standalone + scoped native | detection/command response; no physical shutdown claims |
| Plant boundaries | nominal, lower flow and changed inlet temperatures | native fixed-boundary | retain pass and flagged cases; no new thresholds |
 
Acceptance: reusable Simulink Test harness/test file, parameterized input, requirement ID, explicit assessment, raw result and exported report for each case. Distinguish model in loop from external hardware. Run Simulink Coverage on same test suite in P5; separate fulfilled objectives, uncovered cases and exclusions. Do not equate failed physical tests with failed harness or vice versa.

Implementation: [P4 runner](../P4/README.md). The native hot-running cases are included in Test Manager; P3.2d fault/altered-boundary physical results remain archived rather than included as a new claim. CSV requirement traceability is used because Requirements Toolbox was not in the host product list.

Closeout: [P4 executed evidence](../evidence/host/P4/README.md). 59/59 acceptance simulations and 177/177 custom assessments passed, isolated negative control failed for exactly the intended mismatch, and 1,250 classifier cases passed. No threshold changes. P5 is structural coverage and targeted missing decision/MC/DC analysis.
