# P3.1a — Sampled PI superheat trim and actuator-gain diagnostic

MATLAB R2024b Update 9, Simulink, Simscape Fluids and Stateflow (MATLAB Function API).
Run after saving/closing all previous models:
`bdclose('all'); run('RUN_P31A.m')`
Upload evidence ZIP, even if a run fails.

## P2.6b closure within scope
All five scheduled-opening runs completed, four former flags cleared, no compressor vapor warnings in console. Tight runs: minimum SH 4.35443 K at 2850 rpm; minimum evaporator approach 3.55741 K at 3150 rpm. Native logged mass vs independent port-integral maximum discrepancy <=2.49 micrograms in tightened runs; total charge variation near machine precision. Native/external net flux integral disagreement <0.0032 J. Absolute charge not validated; independent stored energy still unavailable. Source evidence CSVs and SHA256 of full host archive (saved separately) supplied. P2.6b fixed and scheduled cases are not independent physical experiments.

## Control hypothesis and implementation
Reuse actual successful native model. A sampled superheat PI trim augments the P2.6b feedforward schedule, using compressor inlet pressure and temperature, the same saturation table, a 0.1 s zero-order hold and explicit Unit Delay on command and integral state. No continuous algebraic control loop. Setpoint 5.45438033575 K (prior nominal steady state, to avoid artificial setpoint change); nominal effective geometric area 1.64650625390341e-6 m². Sign: high SH opens valve. Gains in normalized area units Kp=0.002/K, Ki=0.001/(K s). These are provisional conservative values motivated by inferred static sensitivity (-159 to -217 K/fraction from prior fixed vs scheduled comparisons at the two speeds); not identified dynamic gains and not tuned on this new campaign. Integral constrained ±0.05; command constrained 0.90–1.10 nominal; conditional integration when command saturates. Initial command nominal, integral zero. Actual area applies a synthetic multiplicative gain loss; no actuator lag or hardware safety claims.

Six 120 s runs, 30–40 s ramp, hold through 70 s, recover by 80 s:
- nominal PI feedback
- 2850 rpm PI feedback
- 3150 rpm PI feedback
- 3000 rpm 2% valve area gain loss, feedforward only
- same gain loss with PI
- same gain loss with PI, tight solver
The gain loss is imposed downstream of the commanded valve to emulate a small calibration or authority error, not a sensor fault nor a physical blockage claim.
The feedforward-only comparison also uses a sampled delayed command; this keeps the architecture identical except enable.
Metrics: prior physical flags, minimum SH >=3 K, hold mean absolute SH error <=0.5 K, recovery MAE <=0.3 K. These are prospective diagnostic screens, not manufacturer limits. Compare against prior scheduled baseline and matched gain-loss case. Review native warnings separately; a completed simulation is not necessarily a pass. Raw internal logs, area, controller state, pressures, SH, energy/mass integrals and comparison files retained. Area tracking diagnostic uses reconstructed sampled command; native logs authoritative at discontinuities. No experimental validation.

## Scope and next steps
This is first feedback controller experiment, not completed Stateflow supervisor or Simulink Test. After audit of outcomes, identify proper dynamic response, test sensitivity/rate limits, then build explicit supervisory interlocks, requirements and test harness. Independent segment energy storage remains open; use suitable instrumented HX formulation if necessary.

Built and statically reviewed here; MATLAB execution must occur on host. No parameter represents Bosch proprietary data.
