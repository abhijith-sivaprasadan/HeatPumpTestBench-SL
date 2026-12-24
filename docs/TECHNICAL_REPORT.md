# HeatPumpTestBench-SL | Technical closeout
**Abhijith Sivaprasadan — 23 December 2026 — P1–P5 simulation portfolio snapshot (v1.0.0 candidate)**

[Visual results atlas: 15 reproducible figures](RESULTS_GALLERY.md)

## Abstract
A staged virtual test bench for a synthetic nominal 8 kW heat pump, developed to study requirements-based appliance tests, reproducible thermodynamic calculations, supervisory control and fault characterization. The project progressed from a discrete thermal model to a native two-phase refrigerant/water network, then verified hot-running control, test automation and structural coverage. MATLAB R2024b Update 9 host simulations were independently checked with Python. No Bosch model, manufacturer data, physical appliance calibration, certified safety function, hardware-in-the-loop experiment or production readiness is claimed. AI-assisted implementation and documentation; host execution by the author.

## Physical and computational architecture
![Reduced-order architecture](../P1/figures/architecture.png)

The initial two-state model evolves tank and room temperatures using energy balances, a lumped emitter and hysteresis/interlocks. On fixed heating, the affine system has an analytical matrix-exponential solution; six timestep levels demonstrate first-order convergence in the smooth regime, not across switches. The native cycle uses R134a for reference compatibility: compressor, condenser, variable restriction, evaporator and water circuits. Refrigerant pressures and circulation emerge from the loop, rather than imposed refrigerant reservoirs. Model volumes are incomplete. The P2.1 analytical rating used prescribed air-to-water conditions, distinct from the water-to-water native bench.

For steady property checks, `Q_c = m_dot (h2 - h3)`, `W_s = m_dot (h2 - h1)`, `Q_e = m_dot (h1 - h4)`, and throttling imposes `h3 = h4`. Shaft COP is `Q_c/W_s`, not appliance electrical COP. HX rating uses piecewise-linear refrigerant enthalpy/temperature property tables and integrated reciprocal local temperature approach to determine UA. No installed HX replacement is inferred from this fixed-pressure benchmark.

## Evidence by milestone
| Milestone | Results | Boundary |
|---|---|---|
| P1 | 7/7 gates, 11 scenarios, 475,728 pairwise scalar comparisons; 8 directed passes, 3 exploratory observations | Same-model consistency, not physical accuracy |
| P2.1 | 180 idealized operating points; six saturation-node cross-implementation comparisons | Source genealogy may be shared |
| P2.2 | 57 runs; 49 pass, 8 coarse failures; 9/9 finest and tightened runs | Positive flow only |
| P2.3 | 16/20 native diagnostic passes; alternative 102 fixed-pressure ratings, 34 fine cases, 3 negative tests passed | Native HX model-form open |
| P2.4 | 22/22 native restriction and 12/12 cross-run gates | Forward flow; synthetic effective area |
| P2.5–6 | Native 300 s nominal feasibility; modeled mass conservation; speed perturbation and valve scheduling | Independent stored energy, charge and zero-speed dynamics open |
| P3 | 53 supervisor tests, 1,250 direct classifier cases; P3.3 five acceptance cases plus comparator | Boundary flags preserved; hot-running only |
| P4 | 59/59 Test Manager cases, 177/177 assessments, one intended checker failure; 220,765 audited trace rows | CSV requirement links; no native Requirements Toolbox claim |
| P5 | 165/165 structural cases, 7/7 native cases, 213,103 audited rows | Expected-behavior checks include known design limitations |

## Control and experimental design
The outer control sets compressor speed from capacity or water-outlet temperature; the inner loop trims valve area to regulate suction superheat. Standalone Stateflow modes are Standby, Precheck, Heating, FaultLatched and Postrun. Supervisor commands derate a hot-running plant rather than starting/stopping a physical compressor. Under a +2 K sink variation the P3.3 feedback error reduction relative to the simulated open-loop case was 97.8969%; the unreachable capacity case saturated at 2700 rpm and 7369.53 W. The P3.2d cold-source and combined-boundary cases triggered wet-inlet warnings; reduced evaporator flow fell below 3 K superheat.

![Executed nominal capacity tracking](../evidence/host/P3.3/attempt_02/capacity_nominal.png)

![Executed cold-source flag](../evidence/host/P3.2d/source_colder.png)

## Failure investigations
- P1 license detection incorrectly tested a built-in function; actual Simulink loading replaced the probe. From Workspace required final-value hold. Numerical limits unchanged.
- P2 compressor temperature discrepancies responded to flow-reversal regularization and downstream energy contamination: at 0.01 Pa max suction/discharge error 1.231/2.418 K; at 1e-5 Pa 0.00134/0.03274 K. No universal tuning claim.
- Native HX model-form diagnosis did not qualify the original HX over its envelope; fixed-pressure counterflow rating verified separately, not used to erase native failures.
- P2.4 coarse valve gate failed cross-run checks even though 18 individual cases passed; fine refinement achieved 22 individual and 12 cross-run checks.
- P3 fixed-area and zero-speed runs flagged superheat/wet-inlet behavior. Mapped valve scheduling improved hot-running derates but cannot verify shutdown. P3.3's first build failed final-value source handling; correction preserved thresholds.
- P4 intentional negative changes one permit sample; checker reports precisely one mismatch. P5 initial structural run failed due to a MATLAB-action chart API property; corrected structural-only replay passed. Four stuck-normal inputs are blind spots and low superheat at precheck expiry permits operation for one tick. MC/DC 15/29 retained: 14 masked objectives reconciled, none excluded.
- Release audit identified missing public golden CSVs and two block inventory dependencies. Fixtures reconstruct with exact original SHA-256; inventory derivatives retain consumed fields. No physics or thresholds changed.

## Reproducibility and traceability
[Cross-phase case index](TRACEABILITY.csv) preserves original outcomes and scope, and includes derived labels where no formal requirement ID exists. Individual sources remain authoritative. Replayed P1 Python/host-trace audit, P2 compressor archived export audit, P3 and P3.3, P4 and P5 Python evidence audits; checked 21 archived SHA-256 values, 18 model container ZIPs and 28 public derivative hashes. No MATLAB rerun on independent audit host, CoolProp unavailable there, raw SimulationOutput MAT not decoded. See [release audit](RELEASE_AUDIT.md) and [limitations](LIMITATIONS.md). 
## P6 future work
Obtain supervised bench access and safety procedures; calibrate and synchronize measurements of flow, pressures, temperature and electrical power; construct uncertainty budgets; gather nominal and transient holdout data and compare against fixed predictions. Improve model-form, charge and energy storage, actuator and startup/shutdown dynamics. Address sensor diagnostics and precheck supervision before SIL/HIL target integration. Do not equate any current simulation gate with hardware safety, regulatory approval or measured performance.

## P6 update — native operating-envelope characterization

[Preregistered full campaign completed and independently audited](../evidence/host/P6/README.md): 42/42 completed, 24 PASS, 18 FLAGGED, zero errors. 18 of 35 unique primary conditions passed; seven repeat pairs met numerical criteria. 927,810 exported trace rows checked. Passing conditions delivered 7.252–8.316 kW and model shaft COP 5.027–5.680. All flagged cases began crossing a physical screen before the speed sweep, exposing limitations of inherited initialization and controls under fixed changed boundaries. No new hardware validation.

## P7 diagnostic update

[Executed and audited P7](../evidence/host/P7/README.md): 26/26 full simulations, 3 PASS, 23 FLAGGED, no execution errors. All P6 reference and tightened comparisons matched. The low-flow case recovered with inherited initialization and -4% temporary valve area gain; the explicit water target strategy failed all 12 primary cells, and cold/approach flags persisted. No validated startup, charge or hardware claims.

## P8 diagnostic closeout

[Final investigation](P8_CLOSEOUT.md): all four isolated evaporator runs completed without warnings. Original water tables failed local mass conservation; analytical reference-density control passed both settings but had a different stored mass response. Full coupled continuation unqualified, not attempted beyond nominal anchor. No threshold relaxation or physical model promotion.
