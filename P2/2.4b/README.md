# P2.4b — native pressure-driven expansion valve
Run from this extracted folder in MATLAB R2024b:
```matlab
run('RUN_P24B.m')
```
Upload the resulting evidence ZIP. The script constructs a native Simscape restriction using the exact library inventory obtained in P2.4a-r1, saves the SLX, runs the test matrix and archives raw timeseries, CSV, plots and any errors. Author has not executed MATLAB here.

## Test matrix
12 standard cases: nominal, 0.5x and 1.5x area, pressure ratio sweep 0.2–1, subcooling 2 and 7 K. Six additional smoothing, tighter solver and sink boundary probes. No imposed mass flow. Nominal effective area derived from independent liquid-density Bernoulli reference and assumed Cd=0.64, not fitted to native results. HEM curve diagnostic only. Variable-area Simscape port with fixed constant per solve, not a dynamic actuator or TXV.
Supply -> mass/energy sensor -> variable restriction -> mass/energy sensor -> sink. Both reservoirs prescribe independent pressures. At forward flow sink temperature does not define the advected outlet state; sink independence explicitly tested. Equal pressure case uses same boundary temperature to remove thermally driven effects. Direct port enthalpy and signed energy/mass flux measured locally. No quality sensor available in inventory; no claim of native quality verification.
 
## Gate
All 18 cases: steady, correct local pressure/inlet temperature, mass conservation, energy conservation. Forward cases: positive flow, Bernoulli reference deviation <=5% (nominal <=2%), outlet temperature <=1 K difference, measured and flux-derived enthalpy difference <=500 J/kg. Zero differential: both mass flows <=1e-5 kg/s, no division by zero. 
Six numerical/sink comparisons: flow <=0.5% or 1e-6 kg/s, temperature <=0.1 K, enthalpy difference <=100 J/kg. Area and pressure monotonicity checks required. No post-hoc retuning. Qualification does not establish a hardware valve characteristic or a full loop.
