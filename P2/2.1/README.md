> **Update:** Six-node Simscape/CoolProp cross-comparison passed. See `P2.1_CLOSURE.md` for current qualification scope and limitations. Older candidate notes below remain historical.

# HeatPumpTestBench-SL — P2.1 thermodynamic benchmark (candidate)

P1 v0.2.1 remains separately archived and unchanged. This standalone P2.1 module supplies an idealized steady-state vapor-compression cycle reference before a native dynamic Simscape Fluids implementation. Python execution and internal numerical checks completed; independent property cross-check and Simscape implementation remain open.

## Run

Python 3 with access to PyPI: `python -m pip install -r requirements.txt`, then `python cycle.py`, then `python -m unittest discover -s tests -v`. Results are written to `results/`. Six unit tests were run on the authoring host. CoolProp 7.2.0 HEOS is the property backend; no manufacturer measurements or REFPROP cross-validation are claimed.

## Design assumptions

The reference is an air-to-water 8 kW heat pump at prescribed A7/W35 leaving-water temperature. Evaporating saturation temperature is 2 °C and condensing saturation temperature 40 °C (5 K imposed approach on each side). Superheat 5 K, subcool 3 K, compressor isentropic efficiency 0.70, auxiliary electrical demand 150 W. No pipe/heat-exchanger pressure drops, finite compressor displacement, motor loss beyond the idealized shaft work, defrost, refrigerant inventory, transient heat exchanger dynamics or calibrated controls. Duty is imposed by solving mass flow from condenser enthalpy rise; the envelope study cannot establish deliverable capacity. All parameters are illustrative, not Bosch product data.

R134a is the initial benchmark because the MathWorks documented Two-Phase Fluid Refrigeration example uses it. It is not a recommendation for refrigerant selection or physical charging. R290 and R32 are included as virtual sensitivity cases only. Real equipment with these fluids requires qualified, compliant hardware and trained personnel. No practical charging, pressure vessel or flammable refrigerant procedures are part of the project.

## Cycle equations

1. Compressor inlet: evaporating pressure, superheated vapor. 2s. Isentropic compression to condenser pressure. 2. Actual compressor discharge: h2 = h1 + (h2s-h1)/eta. 3. Subcooled liquid leaving condenser. 4. Ideal isenthalpic throttle: h4 = h3. Qcond = m_dot(h2-h3), Qevap = m_dot(h1-h4), Wshaft = m_dot(h2-h1), COPcycle = Qcond/Wshaft. COPwithaux = Qcond/(Wshaft+150 W). Compressor shaft work is treated as electrical input for this idealization; actual motor/drive efficiency is not yet modeled. The saturation-temperature Carnot COP is a reference, not a proof of external-reservoir exergy performance.

## Numerical verification

- 180 cases: three fluids, five ambient temperatures, four leaving-water temperatures and three isentropic efficiencies. All solved the nominal cycle equations; not a validated equipment operating envelope.
- Six unit tests cover energy conservation, pressure/phase topology, expected sensitivity trends, ideal compression, rejection of invalid input and thermodynamic consistency.
- 15 saturation points checked via the Clapeyron equation: finite-difference saturation pressure derivative versus latent heat divided by T times specific-volume change. This tests thermodynamic consistency of one EOS, not independent property accuracy.
- The energy residual is an algebraic identity evaluated numerically; no experimental validation claimed.

## Next on MATLAB R2024b

1. Open Simulink, search the Examples browser for **Two-Phase Fluid Refrigeration** (MathWorks). Inspect the R134a property table, compressor, condenser, evaporator and expansion device; do not overwrite the supplied example. The exact example availability/model naming depends on release.
2. If available, open and run the example with its default inputs. Send the screenshot of the model and its Model Explorer/solver output (or error) plus the model name. Do not copy the example to a public repo without checking licensing.
3. We will build our own native Simscape circuit and verify steady points against `results/nominal_states.csv` under matched assumptions and property convention. Match enthalpy differences, pressures and temperatures rather than assuming absolute enthalpy reference offsets agree. Before closing P2.1, cross-check at least selected saturation/property points against an independent authoritative reference or the Simscape R2024b property tables; report common-source limitations. Then qualify the physical components and hydronic load separately.

## References

- CoolProp High-Level API / examples: https://coolprop.org/coolprop/examples
- MathWorks Two-Phase Fluid Refrigeration: https://www.mathworks.com/help/simscape/ug/two-phase-fluid-refrigeration.html
- MathWorks twoPhaseFluidTables: https://www.mathworks.com/help/simscape/ref/twophasefluidtables.html

No proprietary example files are included.
