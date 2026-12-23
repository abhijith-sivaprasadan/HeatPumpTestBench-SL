---
title: "HeatPumpTestBench-SL"
subtitle: "Model-based development, functional verification and experimental research for residential heat pump appliances"
author: "Prepared for Abhijith Sivaprasadan | Independent engineering portfolio"
date: "22 December 2026"
lang: en-GB
geometry: margin=23mm
fontsize: 10pt
---

# Executive summary: what is delivered

This project is intended to prepare for the Bosch Thermoteknik AB Test & Development Engineer for Heat Pump Appliances role in Tranås. It combines thermal-fluid modelling, supervisory operating logic, laboratory-style test definition, fault injection, verification and quantitative data analysis. It is an independent generic appliance project, not Bosch intellectual property, a commercial product design, or proof of experimental qualification.

**Current package status (v0.1):** a portable starter with actual source, a locally executed synthetic Python L0 reference, a MATLAB version of the model, a generator for a real Simulink SLX on a licensed host, a separate Stateflow chart generator, draft Test Manager and coverage scripts, preliminary requirements, CAD proxies and experimental protocols. MATLAB/Simulink is absent from the authoring environment; no MATLAB, Stateflow, Simscape, Test Manager or Coverage execution is claimed. Native SLX files must be generated on the target licensed host. The L1 and L2 physical models are implementation tasks, not bundled finished models. No real heat pump data have been imported; neither home bench measurements nor field validation have been performed. All targets below are proposals unless results explicitly say otherwise.

The local reference suite passed eight directed predicates and logged three exploratory cases without labelling them passes. A 60-combination preliminary envelope sweep was executed; its 900 s transients are not steady-state or seasonal performance metrics. Twelve CAD component STEP files were re-imported and verified for valid solid geometry and volume agreement. The package provides the reproducible scripts, raw local traces and figures.

The candidate should apply without waiting for the entire project. First establish a defensible L0 model with personally understood equations, then add formal test tooling, higher-fidelity plants and measured evidence. Never claim use of an unexecuted toolbox as experience.

![Architecture of the planned programme.](../figures/architecture.png){width=95%}

## Bosch-role mapping

| Advertised responsibility | Work product |
|---|---|
| Prepare hardware, software and functional tests | Requirements, directed stimulus, assessment criteria |
| Commission and troubleshoot test systems | Physical model commissioning, solver and initialization audit |
| Convert requirements into test cases | Traceability matrix, harnesses and boundary tests |
| Analyse results and document findings | Time series, metrics, pass/fail reports |
| Test hardware and control interactions | Common controller and multiple fidelity plant variants |
| Communicate progress and resolve issues | Issue log, evidence registry, reproducible regressions |

The role welcomes applicants who can develop heat pump expertise on the job. The strongest narrative connects previous Siemens Energy instrumentation, LabVIEW/NI-DAQ, heater failure root-cause work, KTH thermal laboratories and professional software testing with model-based appliance verification. These projects do not replace actual hardware testing experience.

# Scientific questions and study design

RQ1: how accurately can a reduced-order thermal model reproduce the dynamics of a more detailed network, under the same controller and initial conditions? RQ2: how do ambient temperature, water temperature, circulation and demand affect heating performance? RQ3: how do supervisory operating strategies affect compressor starts, temperature regulation, delivered energy and electricity? RQ4: which faults are observable and can be detected without excessive false alarms? RQ5: how do requirements-based tests and structural coverage complement one another? RQ6: how closely can the model agree with withheld experimental observations?

Hypotheses: low-order models are adequate in parts of the operating domain but may miss transient details; hysteresis, timed interlocks and modulation can affect cycling and comfort; persistence checks can reduce nuisance alarms but may delay detection; nominal tests miss meaningful control branches; even complete structural coverage does not demonstrate physical validity.

Do not turn hypotheses into asserted conclusions. Define outcomes and tolerance scales before executing comparisons. Preserve negative results and failed numerical conditions. Use the same input profiles, sample rates, initial conditions, parameter sets and appropriate clocks across model levels or controller variants.

## Tools and responsibilities

| Product | Intended function |
|---|---|
| MATLAB / Simulink | Numerical reference, model construction, automation |
| Stateflow | Discrete modes, interlocks, timers, reset |
| Simscape / Simscape Fluids | Physical energy exchange, thermal liquid and two-phase refrigerant |
| Simulink Test | Harnesses, stimuli, baseline and temporal assessment |
| Simulink Coverage | Decision, condition, MC/DC and boundary coverage |
| Requirements Toolbox | Requirements linked to tests and implementation |
| Fault Analyzer | Timed/conditional faults kept separate from design |
| Design Optimization | Parameter estimation with measured observations |
| Simulation Data Inspector | Aligned signal and time-series inspection |
| System Composer | Optional architecture and interface registry |
| Design Verifier | Optional targeted coverage/test generation or property analysis |
| Simulink Coder / Embedded Coder | Optional SIL equivalence of generated controller code |
| Simulink Real-Time | Future supervised HIL; not achieved here |
| Report Generator | Optional report export from actual executions |

Project values and hypotheses are stored as source rather than relying on UI configuration alone. Check installed products and licensing; 'ver' lists installations, not guaranteed license access. Sources for product APIs appear in the references.

# Appliance and model boundaries

Generic residential air-to-water appliance, not a reconstruction of any commercial Bosch model. Refrigeration cycle: compressor, outdoor evaporator, condenser transferring heat to water, expansion valve, connecting passages, fluid inventory and sensing. Water side: pump, nominal flow path, buffer volume, heat emitter and building thermal load. Controller: temperature demand, compressor enable/capacity, pump precheck, minimum on/off times, fault latch, shutdown and reset. Optional fan speed, outdoor coil icing and defrost are later studies requiring additional physical models and validation.

![Actual exported conceptual STEP assembly rendering. Geometry is envelope/planning only.](../figures/cad_layout.png){width=88%}

CAD contains 12 individually editable-through-STEP reference proxy solids and STL exports plus assembly STEP. Dimensions are millimetres. Nominal base is 900 x 430 x 30 mm; outer geometry is illustrative. The compressor, heat exchangers, fan, pump and buffer are simple packaging proxies, not functional models. Nothing is pressure-rated, airflow-validated, interference-qualified, manufactured, or safe to build. There is no refrigerant tubing, electrical wiring, pressure specification or machining drawing. The CAD geometry is separate from network parameters: importing a housing mesh does not define heat transfer or flow. Use it for communication, spatial planning and future supervised design only.

## Initial configuration and SI units

| Property | Proposed starting value |
|---|---:|
| Heating capacity at reference | 8 kW |
| Water setpoint / nominal return | 35 / 30 deg C |
| Water thermal capacitance | 418,000 J/K (100 kg ideal water) |
| Building capacitance | 3,000,000 J/K |
| Nominal water flow | 0.383 kg/s |
| Building heat-loss coefficient | 180 W/K |
| Emitter coefficient | 360 W/K |
| Tank loss coefficient | 8 W/K |
| Nominal COP | 3.5 |
| Auxiliary powers | Pump 60 W; fan 90 W |
| Time step | 1 s |
| Normal minimum off/on | 120 / 60 s |
| Precheck / postrun | 30 / 20 s |
| Simulated flow availability threshold | 30% nominal |
| Simulated temperature trip | 55 deg C |

Illustrative values only, not Bosch, renewable performance certification or safety settings. COP/capacity curves are synthetic bounded affine maps, not fitted manufacturer characteristics. The envelope sweep includes 55 deg C demand near the illustrative trip threshold; do not treat it as normal successful operation. Heating control should explicitly respect the admissible operating domain.

# Physical theory and model fidelity

For the refrigerant circuit, with states 1 compressor inlet, 2 compressor outlet, 3 condenser outlet, 4 evaporator inlet:

$$\dot W_r=\dot m_r(h_2-h_1),\qquad h_2=h_1+(h_{2s}-h_1)/\eta_{is}$$
$$\dot Q_c=\dot m_r(h_2-h_3),\quad h_4=h_3,\quad \dot Q_e=\dot m_r(h_1-h_4).$$

Steady throttling neglects heat and work exchange. Motor/drive and auxiliary consumption must be included in appliance electric input. Compressor and heat exchanger transient storage complicate steady energy relations. Do not equate $\dot W_r$ to measured electrical input without a declared efficiency model.

$$COP_{heat}=\dot Q_{useful}/P_{electrical,total},\qquad \dot Q_w=\dot m_w c_p(T_{sup}-T_{ret}).$$

For L0 the tank and room form two coupled lumped capacitances:

$$C_w\dot T_w=\dot Q_{HP}-\dot Q_{emit}-UA_w(T_w-T_a),$$
$$C_b\dot T_b=\dot Q_{emit}-UA_b(T_b-T_{out}).$$

The discrete prototype uses explicit Euler, a synthetic emitter conductance scaled by flow, and setpoint-dependent supervisory demand. The room state is simulated, but the temperature controller determines heating demand via the water setpoint and external enable flag, not a feedback room thermostat. Water flow is prescribed by pump command times a fault factor, not solved from pump and pipe curves. No refrigerant pressure, phase change, defrost, DHW, pump curve or stratified tank is implemented in L0. The independent fixed-heat tank calculation is a narrower limiting check, not a real appliance result.

The discrete energy residual checks differenced stored energy against heat minus external losses; emitter exchange cancels internally. Small residual is bookkeeping verification, not physical validation.

| Fidelity | Model | Status |
|---|---|---|
| L0 | Two thermal states, synthetic COP and flow, discrete controller | Python executed; MATLAB and SLX generation pending host |
| L1 | Simscape thermal-liquid network, pump, pressure drops, volumes | Planned |
| L2 | Two-phase refrigerant, compressor, heat exchangers and valve, coupled water loop | Planned |

A shared controller interface and log schema allow comparative testing. Higher fidelity is not ground truth. Report both accuracy and compute cost; do not use expensive L2 for every test until the plant is qualified.

# Getting started and implementation sequence

## Phase 0: establish environment

Extract ZIP with folder structure intact. From MATLAB change to the extracted project root, run 'ver' and open small product examples. Run RUN_ME.m directly or the Windows/Linux batch helper if MATLAB is on PATH. The script runs MATLAB reference first, then generates and runs L0 if Simulink is available. If model already exists the generator refuses to overwrite it; run_simulink loads the existing model, so archive current models if you need clean regeneration. Keep model version and script changes synchronized. The generator uses the documented Stateflow.EMChart interface to write a MATLAB Function block and standard Simulink blocks, a From Workspace input, Unit Delay state storage, a parameter constant and To Workspace logging. API usage is based on documentation, not locally executed.

The MATLAB reference is pure discrete computation; the SLX runner compares the generated model against the same algorithm. This detects integration or logging mismatches, not independent physics errors. Neither result is provided as executed here. If an API fails on your release, retain exception and repair it; no hidden license or download workaround. Check model path, array dimensions and sample times before interpreting any traces.

Phase 0 acceptance: actual product launch and version recorded, reference output and trace files generated. Use the optional Python environment to regenerate local reference figures and CAD. No software installation or license activation is automated.

## Phase 1: specify and qualify L0

Read hp_params.m; explain all eighteen parameters and assign units. Derive and independently check the pure tank response: 8 kW applied for 600 s to 100 kg water at 4180 J/(kg K) gives 11.4833 K rise, or 41.4833 deg C from initial 30 deg C. Then run the directed control scenarios. Inspect parity of MATLAB direct loop and generated SLX trace; check timestamps, shape and precision. Observe the actual simulated tank and room, command, pump, flow, power and fault outputs. Change the step from 1 to 0.5 and 0.25 s only after ensuring timer logic and scenario sampling are compatible; compare state outputs and discrete transition events at aligned time points. Record solver or time-step results; no target is considered passed until executed.

Use a data dictionary or model workspace for design parameters; the starter uses a model workspace with parameter vector to keep setup portable. Future iterations should replace positional vector parameters with named buses or structured types and explicit physical units. Compare closed-loop stability and sensitivity across the controller variants once they exist.

## Phase 2: build L1 in Simscape Fluids

1. Create a separate thermal liquid network model. Select the working fluid, configure one Solver Configuration block for each physical network, introduce appropriate references, pipes, pump, reservoir or volume, sensors and thermal coupling.
2. Establish pressure and flow at an independently known operating condition.
3. Derive pipe pressure drop using Darcy-Weisbach $\Delta p=f(L/D)\rho v^2/2$ for a simplified straight pipe. Match friction assumptions and compare.
4. Insert an independently supplied heat source, tank and emitter. Compare tank energy and measured flow.
5. Connect controller through physical signal converters, log pressure/temperature/mass flow.
6. Apply flow restriction, pump capacity degradation and transient heat input. Compare against L0 within matched conditions.
7. Save physical parameter source register, solver configuration, conservation and convergence evidence.

Do not add all components at once. Check mass balance and pressure sign before attaching controller. Simscape needs working fluid definitions, physical network references and correct unit conversion. L1 does not measure conductance from CAD proxies.

## Phase 3: build L2 using documented example as a learning reference

Use the documented Residential Ground Source Heat Pump example as a reference to understand two-phase network structure; it uses ground source, R410a and hot-water radiators, not an actual Bosch air-source appliance. Learn from it, cite it and create an original system for this scope. Do not redistribute proprietary supplied example files. Start with fixed source and sink boundary conditions. Configure fluid properties and initial mass/energy states using supported property data. Establish compressor, evaporator, condenser and expansion behaviour. Record enthalpy/pressure at states, superheat, subcooling and cycle balance. Use physically justified heat exchanger parameters; do not infer them from appearance. Replace simplified boundaries with water network and appropriate air-side source only after the simple cases converge. Track initialization, solver tolerance changes and invalid states. Refrigerant property and equipment boundary validation remain necessary.

Use no live refrigerant, pressure vessel, mains wiring or appliance safety bypass at home. Actual appliance work requires an equipped supervised laboratory.

# Controller and requirements

Develop Stateflow supervisory states Standby, Precheck, Heating, Postrun and Lockout. A reset is an explicit event with verified preconditions. Mode commands, sensor validity, flow confirmation and fault logging are separate from physical plant state. Startup checks and off-time constraints prevent immediate normal restart; critical fault detection must override normal run-time requirements. Normal stop may respect minimum run time; critical protection must not wait for it.

The starter hp_step implements explicit numerical modes, not Stateflow. build_stateflow_demo creates a separate chart with limited boolean inputs, fixed timers and differing timer semantics; do not claim equivalence. First test it under nominal and fault stimuli, expose explicit age/off/bad-input/fault code interfaces, implement all requirements, then replace or integrate controller only after back-to-back verification. A separate chart may require release-specific transition positioning and data type adjustments.

Compare A (simple thermostat), B (hysteresis, timers and protections), C (modulating capacity controller with protections) as planned alternatives. Only the B-like discrete starter is implemented. No claim is made about superiority or energy savings.

Requirements CSV states what currently can be assessed. Proposed extensions include temperature regulation tolerance/settling, supply setpoint envelope, mode reporting, sensor plausibility, detection deadline, latched diagnostics, actuator mismatch and fault prioritization. Assign each requirement numerical criteria and verification method before running tests. Trace requirement to controller implementation, stimulus, assessment, run evidence, verdict and change record. Use Requirements Toolbox to link test case and implementation; use CSV as the portable baseline. Example: FR-003 minimum compressor off time normally 120 s; cycling test monitors start/stop times; fault response supersedes normal minimum run. Investigate infeasible constraints rather than silently relaxing targets.

# Formal testing and fault experiments

Unit-test functions individually, integration-test sensor/controller/plant interfaces, and exercise the complete appliance in model-in-the-loop tests. In Simulink Test, create a harness around the controller and another closed-loop harness including a plant; define stimulus, expected outcome and temporal assessments independently. For each test add input scenario overrides or explicit input sequence, capture outputs, assess time conditions, attach requirement and save results in versioned test file. Test Manager draft helper creates only a nominal simulation case without assessment; it must not be interpreted as accepted functionality.

| Initial scenario | Local status |
|---|---|
| Normal / no demand | PASS / PASS |
| Invalid sensor / lost flow | PASS / PASS |
| Startup with zero flow / overtemperature | PASS / PASS |
| Reset / rapid cycling | PASS / PASS |
| Plausible biased sensor / stuck sensor / cold ambient | OBSERVED / OBSERVED / OBSERVED |

The local Python predicates check temporal commands, latch behaviour, selected timing conditions and energy bookkeeping. Tests do not cover every state transition, sensor failure or requirement. Bias and stuck-at-30 are specifically exploratory because reliable detection is not implemented. Overtemperature test begins above the synthetic threshold. The controller assumes an additional ideal independent tank temperature for overtemperature logic; it is deliberately optimistic and must be replaced with a stated realistic sensor for research on observability. A fault injection's true state must not be leaked to detection logic. Real faults and controller protections cannot be validated by simulating an assumed perfect detector.

![Actual local reference: reset after invalid signal.](../figures/reset.png){width=95%}

FMEA plan: create fault identifier, subsystem, mechanism, effect, detection rule, mitigations, test case, evidence and unresolved hazard; avoid arbitrary severity rankings presented as certified. Simulink Fault Analyzer can introduce timed or conditional faults separately from design. Start from the fault catalogue CSV. Later extend sensor bias/drift/invalid/stuck, intermittent loss of flow, pump degradation, reduced compressor capacity, actuator discrepancy, heat-exchanger degradation, signal delays, power interruption. Evaluate precision, recall, false alarms, detection delay, recovery time and unobservable cases; do not give false certainty to plausible bias. A research campaign might screen 12 faults by three meaningful severities, three conditions and five reproducible noise traces (up to 540 combinations, not completed). Preserve coupled faults and negative results.

Coverage plan: collect decision, condition, state/transition and MC/DC metrics plus relational boundary coverage where supported. For a simple AND decision enable = demand AND flow_ok AND no_fault, test TTT, FTT, TFT and TTF to demonstrate individual effect where inputs are reachable. Then add targeted tests to cover reachable branches and justify exclusions. Coverage is not compliance or validation. coverage_nominal.m is a nominal smoke example only. Generated-code SIL equivalence via Embedded Coder is optional after MIL qualification; hardware-in-the-loop requires real target/hardware and supervised laboratory infrastructure. Do not label MATLAB or desktop simulation as HIL.

# Experimental work and validation protocol

Field data: UK Data Service study 9050, Energy Systems Catapult, Electrification of Heat Demonstration Project: Heat Pump Performance Cleansed Data 2020-2023. DOI 10.5255/UKDA-SN-9050-2. The open 30-minute interval dataset study 9209 is also available. Check download and licence, variable definitions, timestamp conventions, heat and electrical boundaries, missing observations, and installation metadata. Do not redistribute large files without checking terms. No data are bundled here; data/README records sources. Split by complete periods/installations before optimization, and freeze held-out observations. Aggregated field data do not validate second-scale interlock response. Report intervals of delivered heat, total electrical consumption, observed operating temperatures and ratio-of-sums COP only when boundaries are consistent. Do not use average interval COP when intervals have unequal energy. Report residual distributions, sample count, bias, MAE, RMSE and error by conditions.

Bench experiment: use a normal container of warm tap water, a scale, thermometer/probe and ambient reading; do not assemble energized or pressurized apparatus. Measure water mass and temperatures over time, repeat same geometry and insulation under similar conditions, repeat different insulation as separate experiment. Template in data/passive_cooling_template.csv. Fit $T(t)=T_a+(T_0-T_a)\exp[-UA t/(mc_p)]$ on one run and compare a separate run of the same configuration. python/fit_cooling.py enforces distinct run IDs, approximately steady ambient and measured CSV rather than generating fake observations. Record evaporation, thermal stratification, sensor lag and ambient variation; report uncertainty. This identifies an effective loss coefficient for a simplified container, not the appliance's real buffer tank.

Published performance maps: select a documented generic device/table; cite exact conditions, units and system boundaries. Reserve separate operating points for validation if available. Synthetic map in prototype is not manufacturer evidence.

Parameter estimation: use Design Optimization or MATLAB least squares against measured observations. Minimize scaled squared residuals, constrain plausible parameters, freeze fitting and estimate uncertainty before held-out evaluation. Assess identifiability; do not fit many cycle parameters to a few aggregate temperatures. Give measurement limitations and model discrepancy as distinct error sources. Never claim validation on calibration data.

# Experiment campaigns and local evidence

Envelope plan: 5 ambient temperatures (-15,-7,2,7,12 deg C), 3 setpoints (35,45,55 deg C), 4 heat-demand levels and 3 controllers, giving up to 180 planned conditions. Screen against allowable model domain and label infeasible cases. The shipped scripts implement one controller and building loss coefficient multipliers (0.25, 0.5, 0.75, 1) rather than prescribed percentages of delivered load: 60 short synthetic transients. python/campaign.py and MATLAB run_campaign.m generate them. No claim of steady or seasonal efficiency. Record heating/electric energy; ratio of useful heat at defined boundary to electricity only. In the starter Q is heat injected into tank, not heat delivered to the room, so reported interval_COP refers to tank boundary. Record mode, fault flags, starts and final temperatures. Do not compare directly with field COP unless boundaries match.

Compare controllers on identical profiles: startup, demand change, cold ambient, low circulation, setpoint transitions, power restoration (future), fault clear, and randomized noise with stored seeds. Quantify starts, time within temperature band, overshoot, delivered heat, electric energy, room response and run time. Compare L0/L1/L2 under matched conditions. Perform dt or solver tolerance sweeps, ensure inputs and timer events align; physically distinct models need appropriate error and verification tolerances.

![Actual Python reference: normal operation, synthetic input.](../figures/normal.png){width=92%}

![Actual Python reference: invalid sensor at 300 seconds.](../figures/invalid_sensor.png){width=92%}

Independent analytical pure tank check: predicted 41.4832535885 deg C; discrete scalar result 41.4832535885 deg C; absolute difference about 3.27e-13 K from rounding under ideal constant-power assumptions. This is a separate simple scalar update, not proof the closed-loop heat pump is physically accurate. The reference campaign results and traces are found under results/python_reference. MATLAB comparison is a future same-algorithm equivalence check.

# Qualification, evidence and timeline

| Gate | Target and stop criterion |
|---|---|
| Q0 | Software actually installed/licensed; record version and product availability |
| Q1 | Unit check and independent reference calculations before integrating |
| Q2 | Mass/energy conservation with justified scales; proposed integrated residual <= 0.5% for selected physical cases |
| Q3 | Time-step/solver convergence; provisional 0.1 K and 1% energy differences for selected cases |
| Q4 | Physical validity in declared operating envelope; no invalid properties/states accepted |
| Q5 | Defined directed requirements tested including edge cases and fault priority |
| Q6 | Coverage analyzed, exclusion justifications and unresolved branches recorded |
| Q7 | Measured held-out evidence and uncertainty where available |
| Q8 | Repeatable scripts, checksums, configuration and source versions frozen |

All targets must be locked for the relevant case before testing and justified. Do not widen tolerances merely to make results pass. Current evidence only supports local Python directed tests, arithmetic and CAD integrity. Formal requirements verification, convergence in actual Simulink/L1/L2, calibrated model and field validation remain unresolved.

Proposed 14-day / 80-120-hour extension (time estimates depend heavily on available products and familiarity). Day 1 environment, specifications, CAD documentation; day 2 L0 analytical verification; day 3 supervisory logic; day 4 practical test harness; day 5 L1 water network; days 6-7 L2 basic cycle; day 8 integration; day 9 faults; day 10 coverage; day 11 measurements; day 12 withheld validation; day 13 comparisons; day 14 report and demonstration. Core 40-60 hours is a useful target, not a promise. Pause rather than rush if a physics or verification failure remains.

First application milestone: personally understand/run actual MATLAB/Simulink L0, explain equations, demonstrate a test failure and correction, then document verified output. Next interview milestone: formal harness and Stateflow implementation plus measured passive experiment, if feasible. Further research milestone: L1/L2, field evidence, parameter uncertainty, SIL, systematic verification. No need to delay job application for the extended scope.

# Handover and use in an interview

Commands:

```matlab
ver
run('RUN_ME.m')
% Optional, after core qualification:
build_stateflow_demo();
create_test_manager_draft();
coverage_nominal();
run_campaign();
```

The optional commands require the relevant products and manual completion of the documented gaps. Review START_HERE.md and docs/CLAUDE_START_HERE.md. Python reference: python python/reference.py; envelope: python python/campaign.py; plots: python python/plot_results.py. CadQuery regeneration: python cad/generate_cad.py. The project contains no MATLAB binary, installed toolbox, license, managed refrigerant dataset, Bosch CAD or proprietary material. CAD and code are independent concept work.

For a portfolio, once actually performed, say: "Developed a generic heat pump model-based verification testbench, defined functional requirements, exercised sensor and circulation fault scenarios, and documented numerical and test limitations." List MATLAB/Simulink, Stateflow, Coverage or measured validation only after personally using them. A report of an intended toolbox workflow is not experience. Explain the AI-assisted contribution honestly. Demonstrate one requirement, the stimulus, the expected response, an actual trace, the test verdict and how a failing case would be debugged. Learn the mathematics and controls yourself before showing complex outputs.

# Reference and source register

Official documentation and dataset sources inspected during the project planning. Source links are for learning and verification, not bundled proprietary example files.

- MathWorks, [Stateflow Chart API](https://www.mathworks.com/help/stateflow/api/stateflow.chart.html) and [Stateflow temporal logic](https://www.mathworks.com/help/stateflow/ug/using-temporal-logic-in-state-actions-and-transitions.html).
- MathWorks, [MATLAB Function block EMChart source interface](https://www.mathworks.com/help/simulink/slref/stateflow.emchart.html).
- MathWorks, [Residential Ground Source Heat Pump](https://www.mathworks.com/help/hydro/ug/residential-ground-source-heat-pump.html) and [Simscape physical modelling techniques](https://www.mathworks.com/help/simscape/ug/essential-physical-modeling-techniques.html).
- MathWorks, [Create a Test Harness](https://www.mathworks.com/help/sltest/gs/create-a-test-harness.html), [Test assessments](https://www.mathworks.com/help/sltest/test-sequences-and-assessments.html), [Test Manager API](https://www.mathworks.com/help/sltest/ref/sltest.testmanager.testfile.run.html).
- MathWorks, [Requirements traceability](https://se.mathworks.com/help/slrequirements/ug/link-requirement-test-items.html).
- MathWorks, [Fault Analyzer](https://www.mathworks.com/help/fault-analyzer/index.html).
- MathWorks, [Coverage metrics](https://www.mathworks.com/help/slcoverage/gs/coverage-terminology.html), [cvsim](https://www.mathworks.com/help/slcoverage/ref/cvsim.html).
- MathWorks, [Parameter estimation data preparation](https://www.mathworks.com/help/sldo/prepare-data.html) and [SIL/PIL](https://www.mathworks.com/help/ecoder/ug/about-sil-and-pil-simulations.html).
- Energy Systems Catapult (2024). [Electrification of Heat Demonstration Project: Heat Pump Performance Cleansed Data, study 9050](https://datacatalogue.ukdataservice.ac.uk/studies/study/9050), DOI 10.5255/UKDA-SN-9050-2; [30-minute data, 9209](https://datacatalogue.ukdataservice.ac.uk/studies/study/9209).

