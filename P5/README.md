# P5 — Structural coverage, priority and fault analysis
Native and structural campaigns independently audited and scoped P5 gate closed using two complementary archives. See ../docs/P5_CLOSEOUT.md. The first structural attempt hit a MATLAB-action chart API compatibility problem; the corrected retry passed. P4 remains frozen. Target MATLAB R2024b Update 9, Simulink, Stateflow, Simulink Coverage, Simscape Fluids and Simscape.

## Run
From repository root, after saving unrelated models:
```matlab
bdclose('all')
cd('P5')
run('RUN_P5.m')
```
For the December 23 recovery, run **RUN_P5_STRUCTURAL.m** instead: it skips the seven already-audited native runs. The resulting ZIP has a separate structural_gate; candidate_P5_gate remains false because this invocation does not run native simulations. Use tools/audit_p5.py with --structural-only, and the original archive with --native-only. Return the entire ZIP printed by MATLAB, even if a gate fails. No new toolbox other than the previously installed products. Native campaign may take several minutes; no interactive steps.

## Structural experiment
The original P3.2a host coverage report explicitly reported supervisor decision 33/33, condition 44/58, MC/DC 15/29; classifier 7/7, 10/10, 5/5. All 14 supervisor gaps have a source-level explanation: a preceding higher-priority transition wins before the redundant condition can evaluate false. See priority_gap_register.csv. Do not waive, filter, delete conditions, or divide by a reduced denominator. The 15/29 is still the actual raw MC/DC count, not a 100% claim.

- Rebuild the exact frozen supervisor, replay 53 scenarios using actual cvsim; compare all output ticks to frozen fixtures during instrumented simulations.
- 96 single-tick critical-fault collision cases (four modes/timing boundaries, three critical fault types, two demand states, two flow states, two superheat states); 8 noncritical timing/priority cases. 8 synthetic stuck-normal and external-diagnostic flag characterizations. Total 112 additional cases, 165 coverage simulations.
- Enumerate all 32 five-predicate combinations per non-latched state, using actual Stateflow transition order checked against the exact guard labels. Count condition evaluations only after preceding guards and preceding short-circuit terms. This is a conservative local Boolean enumeration, not general model checking. Compare all fourteen false-masked conditions to original baseline uncovered objectives. No proof for arbitrary nonbinary demand, unmodelled input sanitization, timing or hardware.
- Generate baseline and expanded HTML reports and CVT, raw numerical coverage counts, all traces and warning counts. Require reproduction of baseline and the expected augmented raw counts; any difference is investigated. The logic retains explicit safety guards rather than optimizing a metric.
- One prospective design weakness: low superheat in Precheck is not checked until Heating; one tick of permit may occur at expiry. Four stuck-normal sensors remain unobservable without independent diagnostics. The expected traces explicitly expose these behaviors, with a separate set showing external invalid flag trips after 10 s. A PASS for a known-limit case means reproducible limitation, not a successful safety test.

## Native fault response
Reuse actual P3.3 generated model, set constant nominal feedforward (3000 rpm), retain controller, plant, existing invalid flag/flow stimulus, and add sensor-only overrides to the classifier for outlet temperature, suction SH and high pressure; do not override the physical PI feedback or thermodynamic boundary. Seven cases: nominal reference, invalid flag, low-flow signal, high-temperature signal, low-SH signal, high-pressure signal and demand withdrawal. Injection occurs at 180 s, run to 240 s. Check exact command-stage and fault values, expected 15 rpm/s derate to 2700 rpm (one-sample delay), sensor override signal, speed agreement, and unchanged fixed boundaries. Compute physical SH, SC, approaches, mass flows at all logged points plus 0.02 s grid. Unexpected physical flags or warnings are retained separately; interface verification is not safety approval. No zero-speed or startup experiment. Pump command not actuated. All physical flags require interpretation before closure.

## Candidate milestone gate
53/53 baseline, 112/112 expanded functional characterizations (including known limitations), baseline/augmented raw structural coverage agreement with prior report, 14 priority-masked conditions accounted for by actual transition order and finite predicate enumeration, seven completed native interface checks and healthy nominal physical reference. Non-nominal physical flags remain open and are explicitly counted; no blanket claim to safe behavior. This is not hardware validation or certification, no Requirements Toolbox links, no claim of independent thermodynamic model. Independent archive audit required. See `tools/audit_p5.py`. No MATLAB execution available on implementation host.

API references: [cvtest](https://www.mathworks.com/help/slcoverage/ref/cvtest.html), [cvsim](https://www.mathworks.com/help/slcoverage/ref/cvsim.html), [mcdcinfo](https://www.mathworks.com/help/slcoverage/ref/mcdcinfo.html), [conditioninfo](https://www.mathworks.com/help/slcoverage/ref/conditioninfo.html), [decisioninfo](https://www.mathworks.com/help/slcoverage/ref/decisioninfo.html), [cvhtml](https://www.mathworks.com/help/slcoverage/ref/cvhtml.html).
