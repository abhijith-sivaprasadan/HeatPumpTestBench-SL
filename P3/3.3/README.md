# HeatPumpTestBench — P3.3 Appliance-level control
**Status: corrected host attempt completed 6/6; five acceptance tests passed plus one open-loop reference. Scoped virtual appliance gate passed.** Requires MATLAB R2024b with Simulink, Stateflow, Simscape and Simscape Fluids. No additional downloads, data sources, CAD or third-party refrigerant libraries needed. Source model is the user's executed P3.2d SLX, not a reconstruction or a MathWorks demo.

## Run
Extract into a new folder. In MATLAB set Current Folder to the extracted HeatPumpTestBench-P3.3 directory. Save/close unrelated models if necessary. Run:
```matlab
run('RUN_P33.m')
```
Upload the ZIP printed at the end. Keep the unmodified source under reference/. The runner saves a generated model, full data, CSV traces, plots, console, requirement screens and summary. Host may need several GB free. The first run performs eight standalone controller assertions; these are not plant verification. Do not ignore a FLAGGED result or edit thresholds to pass.

## Architecture / rationale
Native water-side energy flow sensors Cfo-Cfi provide instantaneous delivered heat rate (W); CTo provides condenser outlet water temperature (K). A 1 s sampled outer controller selects either one. The existing Stateflow supervisor and 1 s applied speed state remain in place. The outer loop is gated by permit and 160 s time; before then the source remains hot-running at 3000 rpm. The original valve map and inner superheat PI are unchanged. Fault injection is disabled; the supervisor remains live. This is NOT a physical startup or safety implementation: supervisory permit loss uses the already limited positive-speed derate, not a qualified shutdown.
 
The nominal measured capacity slope is (7994.289-7369.530)/300 = 2.08253 W/rpm. Local feedforward uses this relation, with P=0.10 rpm/W and I=0.035 rpm/(W*s), +/-250 rpm integral clamp, conditional integration and 15 rpm/s command rate limit. Temperature mode uses the nominal water-side thermal capacity rate 1598 W/K to scale outlet-temperature error and reference offset. Gains are an engineering hypothesis, not hardware-calibrated. Speed constrained 2700–3000 rpm. No extrapolation outside that range. The 1 s speed and integral delays explicitly break the control feedback path. Mapped inner valve controller is inherited from a previously executed model.

## Preregistered campaign
All runs are 320 s, controller starts at 160 s, reference steps at 230 s. Water boundary conditions are FIXED for each run, not time-varying.
| ID | Control | First -> second reference | Physical boundary |
|---|---|---|---|
| capacity_nominal | feedforward + PI | 7550 -> 7800 W | nominal |
| temperature_nominal | feedforward + PI | 307.85 -> 308.05 K | nominal |
| warm_sink_open_loop | feedforward only | 7550 -> 7700 W | sink inlet +2 K |
| warm_sink_feedback | feedforward + PI | 7550 -> 7700 W | sink inlet +2 K |
| capacity_unreachable | feedforward + PI | 7200 -> 7200 W | nominal |
| capacity_refined | feedforward + PI | 7550 -> 7800 W | nominal; tighter solver |

Each normal closed-loop case requires mean absolute tracking error <=75 W (capacity) or <=0.05 K (temperature) in both hold windows 215–225 s, 305–315 s. The intentionally unreachable case must reach the lower speed bound with bounded integral and residual error >75 W, not falsely claim setpoint attainment. Open-loop baseline is REFERENCE, not automatic PASS. All require 2700–3000 rpm, rate <=15 rpm/s, tracking of physical shaft speed at digital ticks, no unexpected supervisor transitions, positive refrigerant flows, SH >=3 K, SC/terminal approach >0, no last warning. Full console must also be audited for earlier warnings. The warm-sink pair must reduce average MAE by >=50%; tighter solver must agree within 0.2 K minimum SH and 20 W final-window capacity. These are development criteria, not Bosch or industry acceptance limits. Plots are output from actual runs; no results invented.

## P3.2 closeout and future work
See evidence/ supplied run output. Nine completed, six passed, two of five altered boundaries passed. The nominal 2700 rpm refinement changed minimum post-derate SH by 0.0001995 K. Low evaporator flow flagged at 2.889 K, cold source and combined boundary had actual wet-inlet warnings. Do not claim a robust environmental operating envelope. P3.2 closed at restricted nominal conditions. Native startup/shutdown, charge and dynamic stored-energy reconstruction, wet compression, defrost, experimental validation, dynamic water boundary actuators, and remaining supervisor MC/DC are open. P3.3 tests use only nominal and previously passing warm sink; all scoped tests passed. Shaft COP excludes auxiliaries/electrical losses and is not appliance COP. No claim of compliance or safety certification. Move to P4 test harness/requirements and fault regression after audit, unless the model cannot run.

## Host attempt 01 (2026-12-23)
See [archived results](../../evidence/host/P3.3/attempt_01/README.md). Set the new From Workspace block to hold its final value; this preserves the original sampled step reference. All six errors retained; no numerical acceptance criteria or gains changed.

## Host attempt 02 (2026-12-23)
[Executed evidence](../../evidence/host/P3.3/attempt_02/README.md): all six completed, five PASS plus one REFERENCE. Independent audit confirms original hold-window metrics and safety-screen values from 199111 trace rows. No console warning matches. Warm-sink error reduction 97.896874%; refinement differences 0.000098493 K and 0.000110834 W. P3 closed with limitations; move to P4.
