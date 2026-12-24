# HeatPumpTestBench-SL — Engineering portfolio
**Abhijith Sivaprasadan | MSc Sustainable Energy Engineering, KTH**

Independent virtual appliance test bench, synthetic nominal ~8 kW water-to-water heat pump. Developed using MATLAB R2024b, Simulink, Simscape Fluids, Stateflow, Simulink Test and Simulink Coverage. Python used for independent exported-data checks. AI-assisted implementation and documentation; host execution by the author. No Bosch model or affiliation.

[Visual results atlas: 15 reproducible figures](RESULTS_GALLERY.md)

## Engineering contribution
- Staged steady and dynamic modelling: refrigerant circuit, hydraulic boundaries, thermodynamic state checks, compressor and expansion restriction experiments.
- Requirements-based tests for normal operation, sensor validity, boundary values, fault precedence, restart and capacity control.
- Investigate numerical errors and preserve failed tests, e.g. compressor regularization sensitivity and low-superheat boundary behavior.
- Automated Test Manager regression, negative checker test, native coverage reports, raw result provenance and independent arithmetic audits.

## Results
| Evidence | Outcome |
|---|---|
| P1 reduced-order equivalence | 7/7 gates, 475,728 scalar comparisons |
| P3.3 warm-sink feedback | 97.9% simulated error reduction against open-loop comparator |
| P4 test automation | 59/59 test simulations, 177/177 assessments, one intentional negative; 1,250 direct classifier cases |
| P5 coverage/faults | 165/165 structural tests, 7/7 native cases, 213,103 audited trace rows |
| Structural coverage | Supervisor 33/33 decisions and 15/29 MC/DC; classifier 5/5 MC/DC; 14 masked objectives explained, none excluded |

![Executed nominal capacity trial](../evidence/host/P3.3/attempt_02/capacity_nominal.png)

## What I would investigate next
Four stuck-normal blind spots, one-tick precheck exposure, cold-source wet inlet and physical startup/shutdown are explicitly open. Native fault tests used sensor-signal injection and positive-speed derating, not hardware failure. Next steps: supervised lab measurements, calibration and uncertainty, validation on independent data, actuator dynamics and hardware-in-the-loop. This project demonstrates virtual test development, not appliance certification or hands-on heat pump commissioning.

Full [technical report](TECHNICAL_REPORT.md), [traceability](TRACEABILITY.csv), [P5 closeout](P5_CLOSEOUT.md), and [limitations](LIMITATIONS.md).

## P6 update — native operating-envelope characterization

[Preregistered full campaign completed and independently audited](../evidence/host/P6/README.md): 42/42 completed, 24 PASS, 18 FLAGGED, zero errors. 18 of 35 unique primary conditions passed; seven repeat pairs met numerical criteria. 927,810 exported trace rows checked. Passing conditions delivered 7.252–8.316 kW and model shaft COP 5.027–5.680. All flagged cases began crossing a physical screen before the speed sweep, exposing limitations of inherited initialization and controls under fixed changed boundaries. No new hardware validation.

## P7 diagnostic update

[Executed and audited P7](../evidence/host/P7/README.md): 26/26 full simulations, 3 PASS, 23 FLAGGED, no execution errors. All P6 reference and tightened comparisons matched. The low-flow case recovered with inherited initialization and -4% temporary valve area gain; the explicit water target strategy failed all 12 primary cells, and cold/approach flags persisted. No validated startup, charge or hardware claims.

## P8 diagnostic closeout

[Final investigation](P8_CLOSEOUT.md): all four isolated evaporator runs completed without warnings. Original water tables failed local mass conservation; analytical reference-density control passed both settings but had a different stored mass response. Full coupled continuation unqualified, not attempted beyond nominal anchor. No threshold relaxation or physical model promotion.
