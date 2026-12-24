# P8 thermal-liquid candidate 01 — failed correction

The candidate uses native rho-table-only mode on both water networks, copying the original active density table, with all other recorded property parameters preserved. R2024b Update 9: three executions, no errors, three FLAGGED. Independent audit of 139,693 rows reproduces all gates; all P6-style physical criteria and predeclared paired physical equivalence criteria pass. The original 1 mg local water mass gate fails for both HX in all three cases. The tightest evaporation residual increased from 4.54619 to 5.68911 mg (~25.1%). The condenser water residual increased from 1.22020 to 1.44993 mg. No property-mode promotion. Full P8 remains blocked.

![Candidate versus original](candidate_comparison.png)

This rules out the simple switch to density-table-only mode as the correction. It does not show that native density-table interpolation is the sole cause. Do not tune a property parameter or change a tolerance to obtain a pass. Next bounded experiment: isolate evaporator with an existing native component bench and a 1 K water inlet offset from nominal, contrasting the default water property formulation against an analytical reference-density control. The latter is not a proposed heat-pump property calibration.

Raw results remain in the uploaded archive. Public files include the case table, candidate audit, property contract, comparison and archive hashes. Windows launcher name collision was observed; the host successfully executed the function directly. The repository launcher is renamed to avoid case-insensitive collision.
