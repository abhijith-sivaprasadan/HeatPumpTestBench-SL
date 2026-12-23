# P2.5b — Native closed refrigerant loop feasibility
## Run on MATLAB R2024b Update 9
Extract the ZIP to a fresh directory, set MATLAB Current Folder to the extracted project root, and run `run('RUN_P25B.m')`. Close any open models from the four component benches before running. Requires Simulink, Simscape and Simscape Fluids. Upload the ZIP printed by the runner, even on a failed build or simulation. No Python required on the host.

## What changes
The P2.5a host archive has byte-identical fixed-area and superheat-controlled CSV copies. Fixed-area: 6/13 feasible; 4 root and 3 pinch rejections. Variable-area superheat target: 11/11 feasible, nominal 8 kW. This is steady synthetic software verification and not measured performance. The enclosed evidence preserves both successful and rejected cases.

The build copies the actual native component masks from previously executed R2024b bench models into a new physical network:
1. Compressor (3000 rpm shaft source, signed torque and speed)
2. Condenser (system-level 2P-TL exchanger)
3. Variable local restriction (Bernoulli, Cd=0.64, geometric nominal area 1.64650625e-6 m²)
4. Evaporator (system-level 2P-TL exchanger)
5. Return to compressor

No refrigerant pressure reservoirs, imposed refrigerant mass-flow sources or external refrigerant sink. The two water circuits have separate pressure reservoirs, downstream flow sources, and energy-flow calorimetry. Refrigerant pressures and circulation must emerge from the coupled model. Water inlet conditions 303.15 K / 285.15 K and 0.382775 / 0.309946 kg/s. R134a. No explicit external receiver or piping at this step.

The source heat-exchanger masks each use 1 L refrigerant volume and nominal initialization with wall thermal mass disabled. These are inherited **unvalidated** assumptions, not a measured total charge. The native HX model form still has known off-design limitations; the P2.3e independent constrained steady model is not silently substituted into Simscape. Optional internal logging is attempted only after block creation. Actual inventory extraction and charge accounting remain open.

## Frozen campaign
Four 300-second runs, nominal speed and valve opening held fixed. Vary reverse-flow regularization 1e-5, 1e-6, 1e-7 Pa, then tighten integration tolerance at 1e-7 Pa. Baseline RelTol 1e-6, AbsTol 1e-8, max step 0.5 s; tight RelTol 1e-8, AbsTol 1e-10, max step 0.1 s. The 240–300 s tail is resampled at 0.5 s for time-weighted averages. Raw SimulationOutput is retained, including internal log when available.

Checks: complete finite signals; relative drift <=0.5% for pressure, flow, shaft signals and water duties; forward flow and pressure lift; positive heat duties and signed shaft power; flow match <=0.1% (absolute floor 1e-6 kg/s for refrigerant); steady heat balance and component residuals <=max(10 W, 0.5% of largest duty); positive superheat and subcooling using a frozen CoolProp 7.2.0 saturation-temperature table, positive terminal approaches (not internal pinch proof). Refinement compares final three runs with <=0.5% relative change in Qc, Qe, power, suction/discharge pressure, inlet flow, <=0.1 K SH/SC changes and all three feasible. Nominal 8 kW deviation is reported, not used to force a pass.

These are prospective engineering screening thresholds, not standards or appliance specifications. A steady flow balance does not prove absolute inventory conservation. Transient energy differences include storage. No claim of experimental validation, startup safety, rated COP, controller performance, or dynamic qualification. Simulink Test / Stateflow integration comes after successful nominal feasibility and independent charge/energy accounting. No actual Bosch hardware parameters.

## Expected files
- generated SLX (or incomplete SLX on build error)
- cases.csv, convergence.csv, summary.json, full console and any error traces
- raw MAT and sampled CSV per successful simulation
- PNG diagnostic plots
- source models and P2.5a host archive retained in this package

## Development environment
Package assembled and statically checked using the supplied component model archive XML; no MATLAB executable available here. The connected model has not yet been compiled or run. Failure to initialize is a legitimate possible outcome and should be investigated using the returned evidence rather than relaxing gates.
