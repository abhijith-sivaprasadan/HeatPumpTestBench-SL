# P3 implementation milestone — 2026-12-23
 
The purpose is model development and reproducible test methodology, not proof of appliance safety. P3.1 and P3.2 are closed for further feature expansion with scoped results. P3.3's implementation is frozen and ready for host verification; P3 as an overall verification milestone is not closed yet.
 
## Executed on R2024b
- P3.1: six runs completed. Five control screens passed; gain-loss feedforward baseline flagged (hold MAE 4.61191 K vs 0.01502 K with PI). Lowest SH in nominal gain-loss feedback trial 3.79741 K.
- P3.2a: 53/53 differential tests, no mismatches, classifier 1,250/1,250 direct cases. Classifier MC/DC 5/5, supervisory decision 33/33 and MC/DC 15/29. Remaining 14 supervisor objectives not waived.
- P3.2b: 7/7 completed; six interface passes. Derate minimum SH 1.57147 K and zero-speed probe wet-inlet warning. Interface pass does not imply physical qualification.
- P3.2c: seven completed; fixed-area fast and slow derates flagged, mapped fast/slow/tight passed. Mapped slow post-fault minimum 5.04435 K. Two zero-speed probes triggered native fully-vapor assertions; no shutdown claim.
- P3.2d: nine completed, six passes, three flags. Nominal 2700 rpm slow/tight post-fault SH difference 0.000199501 K; two of five altered physical-boundary cases passed.
 
| P3.2d case | Min SH [K] | Result |
|---|---:|---|
| nominal_2850 | 4.9891 | PASS |
| edge_2700_fast | 4.2145 | PASS |
| edge_2700_slow | 4.8994 | PASS |
| edge_2700_tight | 4.8992 | PASS |
| condenser_flow_low | 4.2652 | PASS |
| evaporator_flow_low | 2.8894 | FLAGGED |
| sink_warmer | 3.2683 | PASS |
| source_colder | -0.02010 | FLAGGED / native wet-inlet warning |
| combined_boundary | -0.01960 | FLAGGED / native wet-inlet warning |
 
![Nominal slow derate](../evidence/host/P3.2d/edge_2700_slow.png)
 
![Cold source warning case](../evidence/host/P3.2d/source_colder.png)
 
## P3.3 gate (prospective)
Six native cases; five passing screens plus open-loop reference. Exact hold windows, rate/physical checks, MAE, comparison and refinement tolerances are in the runner README. First P3.3 host archive: 8/8 standalone controller assertion groups passed and the model built; 0/6 plant runs completed (identical ApplianceReference configuration error). The source is corrected; rerun pending. [Evidence](../evidence/host/P3.3/attempt_01/README.md). No performance conclusion can be drawn. The MATLAB model cannot be signed off based on repository integrity or static checks.
 
## Project management decision
Do not add further P3.2 suffix phases. Preserve evidence and scope limitations; nonblocking limitations move to P4/P5 or independent research backlog. If P3.3 has blocking runtime defects, fix those without changing thresholds or reporting unexecuted tests as passed. If tests fail physically, report and narrow claims. P4 will formalize existing requirements, harnesses and fault regression.
