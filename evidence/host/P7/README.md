# P7 — Initialization and valve-area diagnostic closeout

**Executed and independently audited; diagnostic campaign closed, physical recovery not established.** MATLAB R2024b Update 9. Pilot: 4/4 completed (1 PASS, 3 FLAGGED), 78,756 trace rows. Full: 26/26 completed (3 PASS, 23 FLAGGED, zero execution errors), 564,226 trace rows. Full includes the four pilot conditions; all four full/pilot parsed trace tables match exactly, so do not count them as independent conditions. No threshold was changed.

![Audited factorial results](factorial_audit.png)

- All four P6 control rows reproduce their classification and recorded capacity/minimum SH exactly. Both tighter repeats retain FLAGGED and satisfy the preregistered numeric comparison thresholds.
- All 26 gain checks, water target realization proxies and modeled two-HX inventory consistency checks pass. All 22 contrasts meet the 0.1% initial modeled inventory matching criterion. Maximum observed inventory span 7.39e-15 kg; not a measurement of physical refrigerant charge.
- The explicit water initialization (i1) failed all 12 factorial cells, including the nominal sham. Nominal i1/g100 minimum SH falls from 4.989 K to -0.018 K, despite the final capacity matching and initial outlet targets being realized. All i1 cases cross a physical screen within 0.024 s in this matrix. Matching water boundary temperatures alone is insufficient to construct a consistent full initial state.
- A temporary -4% valve area multiplier with inherited initialization recovers the low-flow case (minimum SH 2.136 → 4.436 K; min evaporator terminal approach remains positive). Both nominal i0/g96 and i0/g100 pass, but the nominal approach margin falls from 4.319 to 0.356 K at g96. The +4% alternative fails nominal and low-flow cases. Not an optimized or robust controller.
- Cold: all six primary conditions and the tight repeat remain flagged, terminal fault 6 and final 2700 rpm; approach: all six primary conditions and tight repeat remain flagged with negative evaporator terminal approach. The proxy is not a distributed pinch or direct proof of heat reversal. 18 runs contain 24 native warning messages. No failed run is relabeled PASS.

![Low-flow sensitivity](full/figures/lowflow_transient.png)

## Evidence
[Full cases](full/cases.csv), [pilot cases](pilot/cases.csv), [full audit](full/independent_audit.json), [pilot audit](pilot/independent_audit.json), [pilot reproduction](pilot_comparison.json), [diagnostic extraction](full/diagnostics.csv), [matched contrasts](full/contrasts.csv), [initialization settings](full/initialization_settings.csv), [10 original full host plots](full/figures). Both original archives and every original member are identified in the corresponding pilot/full hash registers. Original full trace CSVs, raw MATs, generated SLX and console remain separately held; this is a compact public evidence package. The factorial figure is reproduced with `python P7/python/plot_p7.py`.

## Next decision
Do not continue brute-force tuning of the same imposed targets. Establish a coupled equilibrium initialization (mass, pressure, enthalpy/phase, water states, valve position and speed), verify energy/storage and local HX behavior separately, then challenge that state with controlled boundary ramps against unchanged screens. Use actual experimental data only after appropriate supervised bench access. Current project is already a defensible simulation/test-development portfolio, not a validated appliance.
