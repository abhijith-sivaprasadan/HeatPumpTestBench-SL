# P2.4c — native expansion valve smoothing refinement
Execute RUN_P24C.m in the extracted folder in MATLAB R2024b. Upload the resulting evidence ZIP. Uses the exact saved P2.4b native valve model without rebuilding it.
 
## Evidence from P2.4b
18/18 individual tests passed, 7/8 comparison checks passed. Failed only near-equal pressure (ratio 0.98), q_rev 1e-4 vs 1e-5 Pa: flow difference 1.33865e-8 kg/s, temperature difference 0.0808418 K, port enthalpy-difference shift 119.58776 J/kg >100 J/kg. Signed mass and energy residuals zero in exported data. Nominal flow 0.042419718 kg/s vs 0.042523901 kg/s benchmark (-0.245%). Raw original evidence and failed comparison preserved. No original tolerance relaxed.
 
## Refinement plan
12 original standard cases with q_rev=1e-7 Pa (including equal pressure); two replay cases (nominal, 0.98) at 1e-5, two medium at 1e-6, two tight solver at 1e-7, four sink temperature checks at 1e-7 (290/320 K at both pressures); 22 total.
Check all standard physical and reference criteria unchanged. Require all 22 individual cases plus 12 comparison/monotonicity gates: 2 archival replay checks, 2 adjacent fine/medium smoothing comparisons, 2 solver repeats, 4 sink tests, 2 monotonicity checks. Comparison limits remain 0.5% flow or 1e-6 kg/s, 0.1 K temperature, 100 J/kg enthalpy difference.
Coarse-to-fine differences are separately reported; old failed 1e-4 vs 1e-5 comparison remains evidence that coarse setting is inadequate. No hardware calibration. Native specific enthalpy sensor and advected energy flux are retained separately; note exact flux closure does not guarantee independent sensor state convergence. If the fine pair fails, no native valve qualification; evaluate regularization and sensor consistency further. MATLAB execution pending.
