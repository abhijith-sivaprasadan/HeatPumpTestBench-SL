# HeatPumpTestBench-SL
**Virtual heat pump appliance development and verification bench**
 
Independent engineering portfolio by Abhijith Sivaprasadan. The project uses MATLAB R2024b Update 9, Simulink, Stateflow and Simscape Fluids to explore a synthetic nominal ~8 kW water-to-water vapor-compression heat pump. It is not a Bosch model, certified safety controller, experimental dataset, or production-ready appliance. AI-assisted implementation and documentation; host simulations executed on the author's MATLAB installation.
 
## Portfolio snapshot — P1–P7 campaigns closed within tested simulation scope

[Visual results atlas — 15 figures](docs/RESULTS_GALLERY.md) · [Technical closeout](docs/TECHNICAL_REPORT.md) · [Recruiter overview](docs/PORTFOLIO.md) · [Traceability matrix](docs/TRACEABILITY.csv) · [Release audit](docs/RELEASE_AUDIT.md)
 
| Phase | Evidence-backed outcome |
|---|---|
| P1 | Seven qualification gates passed (MATLAB/Python/Simulink equivalence for reduced-order plant); no native refrigeration validation |
| P2 | Property/component benchmarks and native closed-loop feasibility established within bounded scope; native HX model-form, physical shutdown and independent energy storage remain open |
| P3.1 | Six native inner-loop trials executed; nominal/speed-change and gain-loss feedback screens passed, feedforward-only gain-loss screen did not |
| P3.2a | 53/53 standalone differential tests; 1,250/1,250 direct classifier cases; supervisor decision 33/33; MC/DC 15/29 |
| P3.2b–d | Native model integrated with supervisory commands and coordinated valve map; 6/9 P3.2d screens passed; three boundary scenarios flagged |
| P5 | 165/165 structural tests and 7/7 native interface/physical screens passed; 213,103 independently audited trace rows; 14 priority-masked MC/DC objectives reconciled, raw supervisor MC/DC 15/29 retained. Known blind spots and one-tick precheck exposure remain. |
| P4 | 59/59 requirement-tagged Simulink Test cases, 177/177 custom criteria, expected checker failure, 1,250/1,250 direct classifier cases. Independent audit of 220,765 trace rows and internal Test Manager result XML passed. |
| P3.3 | Outer capacity and condenser water outlet temperature control implemented; 8/8 standalone assertions; corrected native campaign 6/6 complete, 5/5 acceptance tests plus one reference; all preregistered screens passed |
 
See [P5 closeout](docs/P5_CLOSEOUT.md), [P4 executed results](evidence/host/P4/README.md), [P3.3 executed results](evidence/host/P3.3/attempt_02/README.md), [P3 qualification record](docs/P3_CLOSEOUT.md), [limitations](docs/LIMITATIONS.md), [evidence index](evidence/README.md), and [P4 test plan](docs/P4_PLAN.md).
 
## Selected results

![Idealized COP sensitivity](docs/figures/04_p2_cop_envelope.png)

![Native fault and positive-speed derate](docs/figures/13_p5_native_fault_response.png)

Explore the [complete atlas](docs/RESULTS_GALLERY.md) for numerical convergence, component comparisons, feedback, boundary failures and structural coverage.

## P6 — Native operating-envelope characterization (executed and audited)

[Experiment plan and runner](P6/README.md) · [P6 results and audit](evidence/host/P6/README.md). All 42 runs completed: 24 PASS, 18 FLAGGED, zero errors; 927,810 trace rows audited and seven repeatability comparisons passed. Of 35 unique primary conditions, 18 passed. All flagged cases crossed a physical screen within the first 2.5 seconds, before the speed sweep. Scope is the sampled hot-running model, not an appliance-certified envelope.

![P6 native feasibility map](evidence/host/P6/derived_figures/feasibility.png)

![P6 native nominal speed comparison](evidence/host/P6/derived_figures/nominal_speed.png)

## P7 — Initialization and valve-area diagnostics (executed and audited)

[Experiment](P7/README.md) · [Audited results](evidence/host/P7/README.md). All 26 runs completed; 3 PASS, 23 FLAGGED; 564,226 full-campaign trace rows audited. All four P6 baselines and both tightened comparisons matched. Explicit water initialization failed every factorial cell; inherited initialization with temporary -4% area gain recovered the low-flow case only. Cold and approach flags remain.

![P7 audited factorial screens](evidence/host/P7/factorial_audit.png)

## P8 — Coupled quasi-steady continuation (investigation closed; not qualified)

[Experiment and runner](P8/README.md): 11 locked simulations, including a fixed/controlled nominal equivalence, full operating-point restart sentinel, two rates of boundary ramp for each of the cold/approach/low-flow challenges and two tight repeats. [Pilot 01](evidence/host/P8/pilot_01/README.md): nominal physical screens passed, new local mass residual gate failed; controlled and disturbance cases not attempted. [Numerical refinement](evidence/host/P8/refinement_01/README.md): 3/3 runs completed, all flagged; both water-side residuals persist above the unchanged 1 mg limit. [Native audit](evidence/host/P8/native_mass_01/README.md): all 12 residuals reproduced, no duplicate timestamps; [property derivative candidate](P8/tl_candidate/README.md) prepared. [Derivative candidate result](evidence/host/P8/tl_candidate_01/README.md): 3/3 flagged despite physical equivalence; [Isolated evaporator result](evidence/host/P8/tl_isolation_01/README.md): original water tables failed; analytical reference-density control passed both solvers with different storage response. [Final closeout](docs/P8_CLOSEOUT.md): investigation closed, full continuation unqualified and not attempted. P7 screens retained; modeled mass and flux consistency are not independently validated stored energy.

## Architecture
 
```mermaid
flowchart LR
  R[Capacity or outlet temperature reference] --> A[Outer controller P3.3]
  A --> S[Stateflow supervisor / actuator command]
  S --> C[Compressor speed state]
  C --> P[Native refrigerant and water plant]
  C --> M[Valve area feedforward map]
  P --> H[Superheat from actual inlet P and T]
  H --> I[Sampled PI trim]
  M --> I
  I --> P
  P --> W[Water-side heat-flow and temperature sensors]
  W --> A
```
 
![Executed P3.3 nominal capacity control](evidence/host/P3.3/attempt_02/capacity_nominal.png)

The model is hot-running; commissioning bypass and restricted derate are not certified physical startup/shutdown. Shaft COP excludes auxiliary and motor losses.
 
## Reproduce the current milestone
 
Clone or download the repository. For P1 specifically, restore frozen fixtures with `python P1/python/restore_golden.py` (original SHA-256 verified). Open MATLAB R2024b with required products, close previously saved models, and run from the project root:
 
```matlab
cd('P5')
run('RUN_P5.m')
```
 
The [P5 runner](P5/README.md) generates structural coverage reports, fault characterization traces, and a ZIP. The frozen P4 runner (separate) generates Test Manager files, models, traces, results, reports and a ZIP. See [P4 runner README](P4/README.md). The frozen, independently audited P3.3 result can be reproduced separately using [P3.3 runner README](P3/3.3/README.md). To repeat the executed supervisory and boundary campaigns, use `P3/3.2a/RUN_P32A.m` and `P3/3.2d/RUN_P32D.m` after changing into the corresponding folder. Each phase retains its own reference files and source, rather than a silently modified shared model.
 
MATLAB execution was on the author’s R2024b host. A Python evidence audit (not a simulator) can be run at repository root:
 
```sh
python tools/audit_release.py
python tools/audit_p3.py
# Optional, with the original full host archive and pandas/NumPy installed:
# python tools/audit_p33_archive.py PATH_TO_ORIGINAL_ARCHIVE.zip
# python tools/audit_p4.py PATH_TO_P4_ORIGINAL_ARCHIVE.zip
```
 
## Repository structure
- `P1/`: reduced-order test bench, requirements, original research plan, concept CAD proxies (not fabrication designs).
- `P2/`: staged thermodynamic/component/plant work, selected source and evidence.
- `P3/`: inner-loop, supervisor, coordination and outer-loop source.
- `P4/`: automated Simulink Test test generation, requirements mapping and assessments (host executed and independently audited).
- `P5/`: structural coverage, transition priority, sensor fault and native interface characterization (executed and independently audited).
- `evidence/host/`: selected original host results, including unsuccessful cases and archive hashes.
- `docs/`: milestone status, open risks and planned tests.
 
Full raw MATLAB host archives, large traces and nested packages are kept separately, not copied into public Git. See omission/redaction manifests. Model containers are recompressed with anonymized author metadata; all other model archive entries are preserved byte-for-byte. The repackaged P3.3 source was used in the successful host campaign; other repackaged copies and the newly published generated-model copy have not all been independently rerun. No license has been assigned yet.
