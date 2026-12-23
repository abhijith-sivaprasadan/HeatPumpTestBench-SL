# P6 — Native operating-envelope characterization

**Executed and independently audited: 42/42 completed, 24 PASS, 18 FLAGGED, seven repeatability comparisons passed.** See [executed P6 evidence](../evidence/host/P6/README.md). P1–P5 evidence is unchanged. P6 is an exploratory, verification-led map of the same synthetic R134a water-to-water native plant. This is not a product operating envelope, physical appliance qualification, Bosch data, or safe operating recommendations.

## Run on MATLAB R2024b Update 9

Use the repository or the standalone ZIP (contains the exact same public P3.3 SLX and three reference files). Extract fully, set MATLAB Current Folder to the P6 folder, close existing source models after saving unrelated changes, and run a four-case pilot:

```matlab
run('RUN_P6_PILOT.m')
```

Pilot runs nominal 3000 rpm, warmer sink at 2850 rpm, colder source at 2850 rpm, and tightened nominal. Upload the evidence ZIP. A colder-source FLAGGED result can be scientifically meaningful; do not alter thresholds or suppress warnings. A nominal ERROR is a blocker. If pilot runs successfully, execute the entire fixed campaign:

```matlab
run('RUN_P6.m')
```

A fresh run is created every time, including pilot. The 42-run campaign repeats the pilot points so it is self-contained. Prior six-run native campaigns took roughly several minutes on the author's machine; budget approximately an hour or more for 42 runs, including tighter and longer simulations. Exact duration is host-dependent. At least several GB of disk space recommended. The runner reports each case and produces an evidence ZIP, per-case trace, raw time series for nominal/sentinels/nonpass, plan, console, summary and MATLAB PNG maps. No extra MATLAB products beyond Simulink, Stateflow, Simscape and Simscape Fluids are required.

## Research question and experiment

What fraction of a deliberately small sampled fixed-boundary domain is feasible for the **inherited hot-running initialization and coordinated valve controller**, and how do delivered capacity, shaft COP, superheat, subcooling and pressure ratio vary? Distinguish full-run feasibility, endpoint behavior, controller intervention and numerical/settling sensitivity. Do not equate 42 simulations with 42 independent operating points.

The source SLX is the anonymized public copy of the executed P3.3 model, SHA-256 `dcec1976eb7f487ef9fa2ad1fc7e207429d70ac4d3165439d328fa46cccd1aa8`. No physical blocks rewired, no compressor map extrapolation, no newly calibrated equipment parameters. Source and sink water-inlet temperatures are fixed throughout each run; there is no ambient air or defrost model. Source model starts with nominal inventory/initial targets even for changed boundaries. This intentionally captures cold-source initialization exposure rather than proving absence of all alternative steady equilibria.

| Campaign | Count | Design |
|---|---:|---|
| Temperature/speed | 27 | Source inlet 10, 12, 14 °C × sink inlet 28, 30, 32 °C × 2700, 2850, 3000 rpm; nominal flow |
| Water-flow factorial | 8 | Both inlet flow multipliers 0.9, 1.0, 1.1 at nominal temperatures, 2850 rpm; center already in temperature grid |
| Solver repeat | 5 | Nominal three speeds, warmer sink, colder source; RelTol 1e-8, max step 0.01 s |
| Longer hold | 2 | Nominal 3000 and warmer sink 2850; 480 s vs 320 s |
| Total | 42 | 35 unique primary conditions + 7 repeats |

Nominal boundaries: sink inlet 303.15 K, source inlet 285.15 K; condenser flow 0.38277512 kg/s and evaporator flow 0.30994606 kg/s. Base tolerance RelTol 1e-6, AbsTol 1e-8, MaxStep 0.05 s. All enable the same superheat PI and valve map. The outer capacity PI is disabled; its exact feedforward inversion uses reference 7994.288843 + 2.08254*(target rpm - 3000), yielding the requested fixed speed subject to existing permit and 15 rpm/s ramp. The effective valve area remains a measured/controlled **response**, not a separately imposed factorial input. No heating-demand factorial here: fixed speed isolates performance; P3.3/P4 separately cover demand tracking. Supervisor remains live, and a fault may prevent reaching target. Precheck at 120 s, heating permit at 150 s, speed request after 160 s; compressor is hot-running before permit. No true startup/shutdown.

## Locked engineering screens

PASS means all of these are true; FLAGGED means completed trace but at least one screen failed; ERROR means simulation/export/analysis failed. Failed and missing points stay in the data.

- Whole run: SH >=3 K, SC >0, positive terminal approach proxies at both HX, positive refrigerant flows, positive evaporation-side water flow and condenser water flow >=0.30 kg/s; high pressure <1.2 MPa, condenser outlet <328.15 K. No host warning diagnostics or last warning. These are inherited **illustrative model screens**, not hardware safety limits.
- Digital: unchanged supervisor schedule, no fault, valid permit/pump states, applied speed range 2700–3000 rpm and ramp <=15 rpm/s, shaft speed within 1 rpm at digital ticks, 3000 rpm through 160 s.
- Endpoint (last 30 s): same physical limits, positive heating/evaporator/shaft power; target speed error <=1 rpm for settled screen.
- Quasi-steady: final 30 s and preceding 30 s mean capacity differ <=0.5%; mean SH difference <=0.2 K. Averaged water-side heat imbalance |Qc-Qe-Wshaft|/|Qc| <=1%. This is a hold-window residual screen, **not independent dynamic storage closure**.
- Boundary realization: final-window mean water inlet flow within 1% of requested and inlet temperature within 0.2 K.
- Nominal anchor: 3000 rpm PASS and mean capacity within 20 W of 7994.288843 W from prior executed nominal model.
- Repeatability: same classification and <=20 W capacity, <=0.02 shaft COP and <=0.2 K hold SH change; tighter-solver repeat additionally requires min whole-run SH difference <=0.2 K. A repeatable FLAGGED condition is still not feasible. Longer-run difference checks are not proof of asymptotic convergence.

Metrics use the union of native logged timestamps and 0.05 s analysis points, previous interpolation for digital values and linear for continuous values. CSV stores 17 significant digits to retain near-coincident timestamps. Means are time-weighted; COP is ratio of mean heat to mean shaft power, excludes motor/auxiliary losses. Terminal approach proxies are not distributed pinch calculations. The feasible maps display only achieved PASS conditions; no interpolation across flags or unsampled cells. Raw traces and warning logs must be inspected for interpretation.

## Independent analysis

```sh
python -m pip install numpy pandas
python python/audit_p6.py --check-plan
python python/audit_p6.py PATH_TO_EXTRACTED_RUN_DIRECTORY
```

Independent audit recalculates traces, screens, repeat comparisons and nominal anchor. It does not rerun MATLAB. Review warning text, all failed/flagged traces and case classifications before closing P6. The four-case pilot is not P6 completion. Full matrix execution and repeatability are distinct outcomes; no fixed pass-count target was specified. The scientifically correct outcome may be a small feasible region.

## Preparation checks

Plan schema and factorial/repeat construction passed in Python; inherited SLX hash and key logged signal/block strings checked. Independent arithmetic was exercised on the archived P3.3 unreachable-capacity trace (27,016 unique exported timestamps after last-row deduplication of the older 15-digit export; capacity 7369.5266 W, normalized mean residual 4.72e-6, screens coherent). This is a software preflight on an existing **P3.3** result, not a P6 result. No MATLAB installation available in this preparation environment; configuration and plots were subsequently executed in the full author-host campaign.
