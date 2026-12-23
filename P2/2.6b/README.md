# P2.6b — Storage audit and valve scheduling
Run in R2024b Update 9 after saving and closing all previous models:
`bdclose('all'); run('RUN_P26B.m')`
Upload the printed evidence archive. No Python required for MATLAB execution.

## Completed audit (P2.6a)
All five native simulations and 131 internal log columns exported. The original host archive remains separately saved (SHA-256 in evidence/original_host_archive.sha256); this package includes the exported trace data and exact log inventory, console, plots and case results. Audit script (Python + NumPy 2.x) independently compares logged HX mass to integrated port flux at 0.05 s sample times. Reproduce using `python audit/audit_storage.py`.

* Initial model inventory: 0.177049409 kg condenser + 0.031128886 kg evaporator = 0.208178295 kg. Peak-to-peak total logged inventory < 5.6e-15 kg in all 5 cases (machine precision), because compressor/valve are algebraic and the two heat exchangers carry model inventory.
* Max individual-HX redistribution 1.211 g down and 1.689 g up. Tight-run maximum state-vs-integrated-flow mismatch 3.63e-9 kg (3.63 micrograms); coarse maximum 5.31e-8 kg (53.1 micrograms). This supports modeled mass conservation for these scenarios. The numerical screen of 1 mg is retrospective, not a predeclared certification limit. No experimental charge validation or coverage of omitted piping/receiver volumes.
* Down: nominal fixed area leads to min SH -0.01665 K and compressor native vapor assertion in both integrations. Up: min evaporator terminal approach -1.710 K in both integrations. The second may reflect known HX model-form limits rather than a real appliance failure. Do not waive these flags.
* Port-based energy excursions approximately 142.95 J (down), 87.43 J (up). Internal heat-flow pairs cancel to <0.00019 W. Sum of native energy-flux integrals agrees with external port integral within 0.0032 J at the 120 s endpoint. Not independent stored-energy verification: actual internal segment energies are not present in the exported log. Residual steady net external power approximately +0.03475 W, accounted for in logged water-side net fluxes; cause not yet determined. No arbitrary drift correction. MathWorks system-level heat exchanger equations describe segmented mass/energy storage: https://www.mathworks.com/help/hydro/ref/systemlevelcondenserevaporator2ptl.html. Current documentation must not be assumed identical to R2024b protected implementation.

## New hypothesis
Speed-linked valve feedforward may preserve evaporator superheat and terminal approaches during speed perturbations, using the pre-existing independent P2.5a superheat-target solution. No fit to P2.6a transient output. Normalize prior required area scales at nominal speed and linearly interpolate:
* 2850 rpm: ~0.972513 times nominal area
* 3000 rpm: exactly 1
* 3150 rpm: ~1.025427 times nominal area
No feedback, no actuator lag, no claim of appliance control. The underlying plant, solver grid, initial nominal state, ramps, and all prior physical flags are unchanged. Record area command and native actual area for comparison. Warnings must also be reviewed. The fixed-area baseline is included; comparison CSV and refinement diagnostics generated per campaign. Numeric SimscapeLogDecimation setting fixes the P2.6a build error.

If scheduling fails, retain failures, determine whether either limit reflects valve authority or heat-exchanger model form, then move toward feedback and/or spatially resolved heat exchanger model. Stored energy gate remains open until actual independent storage can be reconstructed or a different instrumentable HX is qualified; this trial is diagnostic only and does not depend on falsely declaring closure.

Assembly/static review and Python evidence audit executed here; the MATLAB scheduling experiment has not yet been executed. All parameter values are synthetic and not measured or approved Bosch appliance settings.
