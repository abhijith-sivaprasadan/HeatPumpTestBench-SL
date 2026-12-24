# P8 — Coupled quasi-steady state continuation and operating-point replay

**P8 investigation closed; coupled continuation unqualified.** [Final closeout](../docs/P8_CLOSEOUT.md). Pilot nominal and all three solver refinement repeats FLAGGED by local mass balance. [Pilot](../evidence/host/P8/pilot_01/README.md) and [refinement evidence](../evidence/host/P8/refinement_01/README.md). Do not run the full campaign or repeat brute-force refinement. The instructions below retain the original protocol for reproducibility. This is a new initialization/continuation experiment, not an already qualified solver, appliance startup or hardware model. P7 remains closed as a diagnostic: the water-only target hypothesis failed every explicit-target primary run, and the -4% valve intervention only recovered the low-flow challenge. P8 eliminates the imposed water-only initialization and temporary multiplier. It uses the native coupled model to settle from the known nominal hot-running state, checks sampled state drift, and imposes boundary disturbances without resetting its refrigerant, water, or control states.

## Run on MATLAB R2024b Update 9

Extract the distribution as a new folder. In MATLAB change Current Folder to that extracted folder (containing the two RUN scripts), save any unsaved models, then run:

```matlab
bdclose('all')
run('RUN_P8_PILOT.m')
```

Pilot runs four cases: fixed reference, constant controlled boundary equivalence, full-state checkpoint and resume, and cold source 90 s ramp. First three are strict blockers: if original anchor, boundary equivalence or checkpoint replay fails, the runner stops rather than quietly changing logic. For the cold case a FLAGGED physical outcome is meaningful and does not invalidate execution. Upload the ZIP printed even if an error occurred. Pilot estimate 8–20 minutes, depending on host and logging. Keep multiple GB free.

After pilot audit, run `run('RUN_P8.m')` for eleven scheduled cases (pilot repeats included). Estimated 20–45 minutes or longer, particularly for tighter repeats; no need to run both campaigns before checking pilot evidence.

## Targeted numerical refinement after pilot 01

`RUN_P8_REFINEMENT.m` runs only the fixed nominal model at three settings: RelTol 1e-8/max step 0.05 s; RelTol 1e-6/max step 0.01 s; RelTol 1e-8/max step 0.01 s. AbsTol remains RelTol/100. Compare with the recorded original baseline (1e-6/0.05 s); all physical and mass criteria remain unchanged. The three settings are diagnostics, not substitutes for the full P8 pilot. Archive raw traces and MATs for each, and report all FLAGGED outcomes. Stop on execution error. Audit via the same Python runner. No controlled boundaries are installed during this study.

## Frozen design

Same native P3.3 model, compressor/valve/HX ratings and P6/P7 controls, original nominal 2P and TL initialization, unity area gain. Final target 2850 rpm as in P7. Fixed-boundary anchor and commanded-boundary control use identical nominal signals. R2024b Controlled Reservoir (TL) replaces only the two inlet reservoir blocks; existing flow sources are set to controlled mass flow with unchanged direction and other settings. Pressure, area, water properties and sink boundary are unchanged. The controller does not bypass new faults. All physical tests run continuously from the same nominal initialization; the restart sentinel independently saves a full Simulink model operating point at 240 s and resumes to 420 s, preserving controller/solver state when supported. The nominal continuation is compared to the uninterrupted controlled case, and the restart seam is separately preserved. No production controller tuning.

| Case family | Boundary after ramp | Durations |
|---|---|---|
| fixed / controlled / checkpoint nominal | 30 °C sink, 12 °C source, 100/100% flow | constant |
| cold | 30 °C sink, 10 °C source, 100/100% flow | 30 and 90 s |
| approach | 28 °C sink, 14 °C source, 100/100% flow | 30 and 90 s |
| low flow | 30 °C sink, 12 °C source, 90/90% flow | 30 and 90 s |
| tight repeats | cold 90 and approach 90 | same as parents |

All boundary ramps begin at 240 s and end by 330 s. Final hold extends to 420 s. Original supervisor schedule at 120 and 150 s and speed change after 160 s remain; seed window 210–240 s. Base solver relative tolerance 1e-6, max step 0.05 s; tight 1e-8, max step 0.01 s; absolute tolerance RelTol/100. Compare tight repeats with classification match, mean capacity within 20 W, minimum SH/approach within 0.2 K, and matched initial modeled HX inventory within 0.1%. No adaptive retuning after observing a physical flag.

## Acceptance and evidence

Original P6 screens apply over the entire 0–420 s timeline: SH ≥ 3 K, SC > 0 K, positive terminal approach proxies and flow, pressure and outlet temperature limits; warning-free operation, digital command/speed tracking, endpoint boundary realization, final positive heat and shaft power, endpoint settle/energy residual. Preserve separate P6-style status. Additional P8 screens:

- Sampled integer-second boundary realization within 0.2 K and 1% mass flow, actual valve area/command within 1e-5 of unity.
- Seed window: capacity span ≤0.5%, SH span ≤0.2 K, p1/p2 span ≤0.2%, refrigerant and water temperatures span ≤0.2 K, logged port specific internal energy span ≤200 J/kg, each modeled HX-side mass span ≤1e-4 kg, acceptable SH/SC/approach and final speed. This is a measured quasi-steady criterion, not proof of an exact algebraic equilibrium.
- Modeled two-HX refrigerant inventory span ≤1e-6 kg and initial total within 0.1% of P7 nominal. Each HX-side mass vs internal port mass integral residual ≤1e-6 kg.
- Integrated internal fluxes (both refrigerant and water volumes of both HX) versus external port energy integral: maximum mismatch ≤max(10 J, 1% of peak absolute external integral). Distinct observations of energy flux consistency, **not an independent stored-energy reconstruction**; the archived log did not expose a verified bulk internal-energy state. Port-specific internal energy cannot simply be multiplied by the entire volume mass. Local heat exchanger phase/port states and terminal approach are diagnostics, not a resolved spatial pinch.
- Fixed nominal versus frozen P7 nominal: same PASS, capacity within 20 W and min SH within 0.2 K. Fixed versus controlled nominal and checkpoint versus uninterrupted nominal: same PASS and aligned 0.05 s samples within 20 W capacity, 0.2 K SH/SC/water outlet, 1/2 kPa low/high pressure, 0.1 g each modeled HX refrigerant mass, 3e-8 m² valve area and 1 rpm. The checkpoint seam must meet the same limits.

Artifacts: actual trace CSV with full precision and native timestamps, commanded boundary profiles, internal mass, pressure, port phase/enthalpy, internal energy and energy fluxes; generated models, full checkpoint MAT, seed and restart traces, seam CSV, warning counts and console; screen summary, nominal/cold/approach/low-flow response panels and mass/energy-flux plots. In case of any missing internal log field, build/configuration or replay error, stop/block the shared anchor rather than infer a value.

```sh
python -m pip install numpy pandas
python python/test_audit_p8.py
python python/audit_p8.py --check-plan
python python/audit_p8.py PATH_TO_EXTRACTED_RUN_DIRECTORY
```

## Interpretation

Cold/approach recovery under a ramp would distinguish path-dependent initialization exposure from the original abrupt fixed-boundary test; it would not rewrite P7's classification. Persistence after a verified equilibrium/continuation and matched charge warrants component model-form investigation; it is not proof of impossibility in a real appliance. Compare fast and slow profiles at the identical final condition without changing validation gates. If checkpoint support is unavailable in R2024b or new topology is not equivalent, P8 remains unqualified and the archived evidence defines the next correction.

## Provenance and preparation

Frozen P3.3 source SHA-256 dcec1976eb7f487ef9fa2ad1fc7e207429d70ac4d3165439d328fa46cccd1aa8. Original P7 reference cases copied from audited full archive. Prior R2024b block inventory in P2/2.3b/reference/inventory.json; P2.6b nominal log inventory verified all 52 requested logging paths and units. See preparation_checks.json. P7 nominal seed window has 1,774 samples and capacity span 0.000727 W; this supports choice of the 210–240 s window, not new host results. Eight arithmetic/negative fixture tests and locked design check passed in Python; MATLAB unavailable in this environment. No claim that an SLX generated on the host will compile until the pilot runs. APIs consulted: MathWorks [Save final operating point](https://www.mathworks.com/help/simulink/gui/savefinaloperatingpoint.html), [initial state](https://www.mathworks.com/help/simulink/gui/initialstate.html); native R2024b actual inventory takes precedence over current documentation for block identities.

## Native mass diagnostic

[Read-only extraction and event-aware audit](native_mass/README.md) prepared. The alternative quadrature result leaves all liquid-side failures intact. Do not execute full continuation.

[Native extraction result](../evidence/host/P8/native_mass_01/README.md): all 12 balances reproduced; no duplicate-time correction, water sides still fail. [Controlled TL derivative candidate](tl_candidate/README.md) prepared; no full continuation until qualified.

[TL derivative candidate result](../evidence/host/P8/tl_candidate_01/README.md): all 3 physically equivalent, all FLAGGED at unchanged mass gate. No promotion. [Isolated evaporator test](tl_isolation/README.md) prepared.

[Isolated evaporator outcome](../evidence/host/P8/tl_isolation_01/README.md): all 4 completed, original tables fail both settings and analytical reference density passes both; reference is not physically equivalent in stored mass response. Stop here; full P8 remains unqualified.
