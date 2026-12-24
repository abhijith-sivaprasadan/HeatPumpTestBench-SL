# P8 native mass diagnostic 01

R2024b Update 9 extraction only, all 3 nominal refinement raw objects verified by manifest and loaded. Independent event-aware audit reproduces all 12 legacy end residuals within 1e-10 kg; no exact duplicate timestamps in any mass or port mass-rate series. Refrigerant 6/6 pass, water 0/6 pass the original 1 mg peak residual criterion. No event-handling candidate, no qualification promotion. Original mass-gate failure is not an exporter duplicate-timestamp artefact.

![Native residual and property slope](native_mass_diagnostic.png)

The frozen source SLX specifies separately tabulated rho, beta and alpha on each thermal-liquid network. Comparison of logged endpoint density secant at port A against minus mean port density times a bilinear alpha-table interpolation at mean logged internal pressure and endpoint temperature reveals a much larger mismatch near the evaporator operating point (-0.01452 vs -0.04325 kg/m³/K) than condenser (-0.34346 vs -0.34166). This comparison is approximate: it is not the native interpolation algorithm or internal segment derivative, and does not establish a component defect. The previously inactive density-only table differs by at most 4e-5 kg/m³; copy the original active table exactly for a controlled candidate experiment.

Next [derivative-consistency candidate](../../../../P8/tl_candidate/README.md): switch to density-table-only mode using original active density table, no other property or model tuning, same 3 nominal settings and unchanged acceptance criteria. No full P8 claim. Source MathWorks TL settings documentation https://www.mathworks.com/help/simscape/ref/thermalliquidsettingstl.html .

The entire raw export is retained separately; published summary, native inventory, audit report, 5-second derivative and property slope table are traceable via archive/member hashes. The 5-second trace is for plotting only, not the qualification calculation. Reproduce property diagnostic with P8/native_mass/property_slope.py and native audit with P8/native_mass/audit_native.py.
