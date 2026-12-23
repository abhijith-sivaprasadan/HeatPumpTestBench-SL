# P2.4a — pressure-driven expansion valve benchmark
Run from extracted directory in R2024b:
```matlab
run('RUN_P24A.m')
```
Upload the ZIP printed. This stage audits the reference table and discovers installed valve masks/ports. No native valve simulation or qualification claim yet. The next native bench will use two independent pressure reservoirs, the restriction, two mass/energy-flow sensors, and measured pressure/temperature at each port. Do not prescribe mass flow. Use the actual host mask inventory instead of guessing parameters.

## P2.3e closure
Host evidence archived in evidence/P23E. 102/102 ratings, 34/34 fine comparisons and refinement checks, 3/3 invalid-input rejections; independent CSV audit passes. Scope: fixed-pressure thermal rating only, not a dynamic model or hardware validation. Prior native HX results still only verified at individually passing operating points. Dynamic heat exchanger qualification remains open.

## Valve benchmark
R134a, upstream pressure 1.016593 MPa, nominal downstream 0.314619 MPa; 3 K inlet subcooling, 42.5239 g/s target, 251.942 kJ/kg stagnation enthalpy, ~0.249905 equilibrium downstream quality. No valve geometry data available.
For a steady adiabatic throttle with negligible boundary kinetic and potential energy, h_out=h_in. Check entropy generation and phase state via CoolProp. Two alternative illustrative flow laws:
- liquid-density Bernoulli G=sqrt(2*rho_in*(p_in-p_out));
- homogeneous equilibrium isentropic nozzle flux G(p)=rho(p,s_in)*sqrt(2*(h_in-h(p,s_in))), max over [p_out,p_in], representing possible equilibrium choking. Downstream state is evaluated at h_in, not throat enthalpy.
Effective Cd*A is calibrated ONCE separately for each law at nominal synthetic cycle mass flow. No measured area, discharge coefficient, or evidence that either law describes a real valve. The HEM is a sensitivity comparator; flashing, metastability, slip and valve geometry can change the real flow. No reverse-flow validity assumed.

72 points: 3 inlet subcoolings (2,3,7 K), 8 pressure ratios including nominal and 1 (zero differential), 3 effective area multipliers (0.5,1,1.5). Verify 801 vs 3201 pressure-grid convergence, nonnegative entropy change, forward pressure dependence, zero differential and nominal matching. Python script executed with CoolProp 7.2.0; host table checks and native discovery pending.
Native benchmark acceptance plan: signed mass and energy conservation; positive flow under positive differential; monotonic area response; near zero at equal pressures; nominal flow only after independent nominal calibration; solver and q_rev sensitivity; downstream enthalpy/quality relative to isenthalpic property benchmark. Compare different native loss formulations separately; no HEM agreement imposed as experimental truth.

MathWorks reference: https://www.mathworks.com/help/simscape/ref/localrestriction2p.html (version history: R2024a Bernoulli/control-volume alternatives, R2022b combined fixed/variable area).

## Revision 1: fix grid nesting
Original separate pressure grids caused a small artificial upward HEM step on a choked plateau (maximum 2.60703e-5 kg/s at scale 1.5). The original table is archived. Use a single shared grid per subcooling and resolution, including every outlet pressure. Higher back pressure removes feasible candidate pressures without changing any remaining candidates, ensuring the discrete maximum cannot increase. The corrected data satisfy a stricter 1e-12 kg/s monotonic tolerance for all nine subcooling/area combinations. Maximum coarse/fine relative HEM flux difference is 0.1408%. The host runner now archives evidence even if a check fails. No native simulation or experimental claim is made.
