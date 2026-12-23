# P3 verified simulation milestone — 2026-12-23
 
The purpose is model development and reproducible test methodology, not proof of appliance safety. P3.1 and P3.2 are closed for further feature expansion with scoped results. P3.3's predefined virtual appliance controls campaign passed after correcting the initial reference source configuration. P3 is closed within the tested hot-running simulation scope; hardware validation and physical shutdown remain open.
 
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
 
## P3.3 gate — passed within scope
First attempt: 8/8 standalone assertion groups passed; model built; 0/6 plant runs completed (reference source configuration error). The correction set final-value hold with interpolation off; no acceptance criteria or gains changed.
Second attempt: all six completed, five requirement passes and one open-loop comparator. Independent recomputation from 199,111 trace rows confirms reported results; no warning/assertion matches in full console. All six physical and digital screens passed.
 
| Case | First-window MAE | Second-window MAE | Result |
|---|---:|---:|---|
| capacity_nominal | 0.375901 W | 0.064470 W | PASS |
| temperature_nominal | 0.00024165 K | 0.00005433 K | PASS |
| warm_sink_open_loop | 119.187518 W | 121.301251 W | REFERENCE |
| warm_sink_feedback | 5.045107 W | 0.012675 W | PASS |
| capacity_unreachable | 169.527060 W | 169.526612 W | PASS (expected saturation) |
| capacity_refined | 0.374667 W | 0.064359 W | PASS |
 
Warm-sink average MAE reduction 97.896874% (required >=50%). Refinement difference 0.000098493 K min SH and 0.000110834 W final-window capacity (limits 0.2 K and 20 W). Minimum SH across campaign 3.268324 K, minimum SC 1.311217 K. Unreachable 7200 W reference settles at 2700 rpm and 7369.5266 W, integral bounded. These are simulation metrics within fixed conditions, not measured appliance accuracy.
 
![Capacity control](../evidence/host/P3.3/attempt_02/capacity_nominal.png)
 
![Warm-sink feedback](../evidence/host/P3.3/attempt_02/warm_sink_feedback.png)
 
[Executed evidence and provenance](../evidence/host/P3.3/attempt_02/README.md).
 
## Project management decision
Do not add further P3.2 suffix phases. Preserve evidence and scope limitations; nonblocking limitations move to P4/P5 or independent research backlog. P3.3 has passed its scope; do not extend P3. P4 will formalize existing requirements, harnesses and fault regression.
