# P8 thermal-liquid derivative consistency candidate

**Diagnostic change only; not yet a fix.** Native logs reproduced every previous residual with no duplicate mass/flow timestamps. The frozen R2024b TL blocks use separate density, beta and alpha tables. At the cold evaporator port, observed endpoint density secant and a linearly interpolated alpha proxy differ substantially. This is a lead, not a reconstruction of actual segment derivatives or proof of defect.

The documented density-table-only option computes derivative properties from the density table; test that specific mechanism. Copy the original active density expression into the alternate density field (the formerly inactive table differs slightly), leave units, grids, internal energy, cp, viscosity, conductivity, HX geometry, initialization, control and all other settings unchanged. Retain the original source model hash and all acceptance limits. Source: https://www.mathworks.com/help/simscape/ref/thermalliquidsettingstl.html . Exact enum availability and behavior must be validated on R2024b.

Run on MATLAB: extract package, change Current Folder into it and run `run('START_P8_TL_CANDIDATE.m')`. Three fixed nominal simulations at the same solver settings as refinement 01. The runner records the property contract, warnings, traces, raw MATs, cases, figures and ZIP; upload even on error. Estimated several minutes based on the earlier refinement runtime. No P8 pilot/ramp or restart is executed. Do not run full P8 yet.

Audit: from standalone package, `python verify_candidate.py PATH_TO_EXTRACTED_RUN` (numpy/pandas). Independent original P8 metric audit must pass unchanged for all three runs. Additional paired comparison limits are 20 W capacity and shaft power, 0.2 K min SH/SC and mean water outlet temperature. These are engineering comparison targets selected before observing the candidate. A pass permits a separately documented candidate nominal qualification only; full P8 still requires verified continuation. Any failure remains recorded. Do not tune the properties to match residuals.

MATLAB execution unavailable on preparation host; scripts statically prepared, not host verified.
