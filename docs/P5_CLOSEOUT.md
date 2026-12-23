# P5 scoped qualification closeout — 2026-12-23
STATUS: P5 planned model-in-the-loop gates closed, with open design limitations. Two separate host archives intentionally provide complementary evidence. Attempt 01: 7/7 native cases, all interface and physical screens passed, 146,938 audited rows; structural API incompatibility retained. Attempt 02: 165/165 structural cases, 66,165 audited rows; corrected chart property handling only, frozen supervisor unchanged. Combined: 213,103 trace rows. All 96 critical collision fixtures reproduce priority, with eight additional timing/priority cases and eight stuck-normal/external-flag characterizations. Raw supervisor MC/DC remains 15/29; 14 gaps reconciled to source-level priority masking and individual report entries, not waived. Classifier MC/DC 5/5. See evidence/host/P5/closeout.json and both attempt folders.

## Findings and follow-on work
- Four synthetic stuck-normal measurements were not independently diagnosed, while an externally asserted invalid flag correctly latched the fault.
- Low suction superheat at precheck expiry permits Heating for one sample, then faults at the following sample. This is a demonstrated design limitation, not a protection pass.
- Five sensor-signal injections and demand withdrawal at nominal plant boundaries produce commanded 3000-to-2700 rpm derate. No actual faults in thermodynamic boundary conditions, physical shutdown, pump actuation or hardware safety validation.
- P6 is future work: safe supervised physical instrumentation and data logging, independent calibration and uncertainty, nominal and transient bench correlation, real actuator dynamics, fault detection and shutdown redesign, SIL/HIL only after target/interface and verification plans are defined.
- Portfolio release can be frozen at this milestone; not a production appliance, safety certification, Bosch design or validated digital twin.

Reproduce from repository P5 using RUN_P5.m, or audit original split archives with tools/audit_p5.py --native-only and --structural-only. No MATLAB rerun was performed on the independent audit host.
