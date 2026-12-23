# P6 — Executed native operating-envelope campaign

**Complete and independently audited within the locked simulation scope.** Executed by the author on MATLAB R2024b Update 9, 23 December 2026. All 42 scheduled cases completed; 24 PASS, 18 FLAGGED, zero execution errors. These are 35 unique primary conditions (18 PASS, 17 FLAGGED) plus seven repeats (six PASS, one repeatably FLAGGED). 927,810 exported trace rows independently recomputed; all seven repeatability comparisons and nominal anchor matched. No requirements loosened.

![Discrete map of the executed conditions](derived_figures/feasibility.png)

Of the 27 temperature cases, 12 PASS; six of eight additional water-flow cases PASS. All three speeds have identical temperature-grid classification. Every flagged case first crossed a physical screen within 2.5 seconds, before the 160 s speed command. This is diagnostic evidence about the inherited nominal initialization under fixed changed boundaries; it is **not** proof that alternative initializations or equilibria cannot work. Eight flagged cases satisfy the endpoint physical screen, ten do not (including one cold-source repeat). Neither endpoint recovery nor numerical repeatability converts a FLAGGED condition to PASS.

| Primary condition family | Count flagged | Finding |
|---|---:|---|
| 10 °C source, 28 °C sink | 3 | Initial SH minimum 0.871 K; endpoint recovers |
| 10 °C source, 30 or 32 °C sink | 6 | Compressor fully-vapor assertion; terminal fault 6 and 2700 rpm, regardless of planned speed |
| 14 °C source, 28 °C sink | 3 | Negative evaporator terminal approach persists at endpoint |
| 14 °C source, 30 °C sink | 3 | Negative evaporator terminal approach during initial transient, endpoint recovers |
| Flow 90/90% or 100/90% | 2 | Initial SH minimum 2.136 K or 2.889 K, endpoint recovers |

One tighter repeat of 10 °C source/30 °C sink remains FLAGGED. The 7 warning-bearing runs account for 11 vapor-state warning messages (including repeat). The console's warning messages were matched case by case to the MATLAB diagnostic counts. No observed temperature or pressure limit violation in this campaign. Positive terminal approach is only a simplified proxy, not a fully resolved exchanger pinch or proof of heat transfer reversal.

![Nominal speed sweep](derived_figures/nominal_speed.png)

Nominal boundaries: capacity 7.370, 7.685, 7.994 kW at 2700, 2850, 3000 rpm, respectively; shaft COP 5.413, 5.333, 5.258. Across all **passing** primary conditions, capacity 7.252–8.316 kW and shaft COP 5.027–5.680. All are synthetic modeled shaft ratios, not electrical or seasonal COP. Lowest whole-run SH among passes is 3.106 K (110% condenser flow / 90% evaporator flow). The mean hold SH is effectively identical (~5.454 K) across passing cases; the original MATLAB hold SH color scale exaggerates numerical roundoff and should not be used to infer physical variability.

![Early-time physical screen crossings](derived_figures/initialization.png)

Five tight solver and two extended-duration pairs retain original classifications; largest absolute mean capacity change <1e-8 W, max whole-run minimum SH change among tight comparisons 0.000199 K. These are observed numerical differences for selected repeats, not physical accuracy or global convergence. The near-zero bars on the original repeatability PNG are not missing simulations; consult the numeric audit.

## Evidence files

- [Case metrics (original)](cases.csv), [plan (original)](plan.csv), [host summary (original)](summary.json).
- [Independent trace audit](independent_audit.json), [diagnostic extraction](derived/diagnostics.csv).
- [Original host figures](figures) (12 PNGs), [post-audit plots](derived_figures) (3 PNGs).
- [Original archive hash](original_archive.sha256), [all original archive member hashes](archive_members.json), [public file hashes](public_hashes.json).
- [Analysis script](../../../P6/python/analyze_p6.py) and [independent audit](../../../P6/python/audit_p6.py). With full original archive extracted, run the audit first and then the analysis. Selected early 12 s CSVs in derived/ retain actual logged export rows and selected columns; no fabricated data. The diagnostic CSV records source trace hashes and first/last sampled physical crossings.

The original 241 MiB ZIP is retained separately; generated SLX, raw MATs, all full traces and console are not published in the compact public tree (size and Windows host metadata). The original warning-bearing cases and precise diagnostics remain represented, and original member hashes allow recovery verification. No physical safety, hardware, refrigerant charge, distributed pinch or actual product operating envelope claim. The executed P6 campaign is closed as a bounded characterization, not as resolution of its flagged regions.
