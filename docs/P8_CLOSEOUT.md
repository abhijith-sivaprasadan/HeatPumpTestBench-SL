# P8 closeout — investigated, coupled continuation unqualified

24 December 2026. Project scope: virtual, hot-running, native R2024b heat pump appliance simulation. P8 proposed a fixed/controlled nominal anchor, full state checkpoint, and boundary ramps with a new local mass-conservation screen. The nominal anchor failed at the original 1 mg threshold. No full continuation campaign was attempted. All previous phases retain their original scope and flags.

| Investigation | Observed outcome |
|---|---|
| [Original P8 pilot](../evidence/host/P8/pilot_01/README.md) | 1 nominal executed, FLAGGED. P6-style physical criteria pass, local water mass gate fails. |
| [Solver refinement](../evidence/host/P8/refinement_01/README.md) | 3/3 executed, all FLAGGED. Tighter solver has negligible effect on water-side residual. |
| [Native logging](../evidence/host/P8/native_mass_01/README.md) | 12 balances reproduced; no duplicate timestamps; all six liquid-side checks fail. Alternate PCHIP integration also fails. |
| [Density-table-only candidate](../evidence/host/P8/tl_candidate_01/README.md) | 3/3 executed, physically equivalent but all FLAGGED. Tightest evaporation residual increases from 4.546 to 5.689 mg. |
| [Isolated evaporator](../evidence/host/P8/tl_isolation_01/README.md) | 4/4 completed, no warnings. Original property mode fails both solvers; analytical reference-density control passes both. Native and external sensor balances agree. |

The isolated control provides strong evidence of formulation sensitivity. It does not establish a unique root cause within the proprietary block; its reference density response differs from the original fluid. The control will not replace the original heat pump water formulation. The threshold is not relaxed. No model or qualification promotion and no P8 continuation, restart or ramp result.

## Future work / reopening criteria

1. Obtain and document an independently defensible water equation of state and derivative consistency across the entire expected temperature/pressure range, including the cold-side density maximum.
2. Validate physical property accuracy independently, not against the conservation residual alone.
3. Establish isolated native (or separately implemented) component mass and energy consistency at multiple loads/transients with independent inputs.
4. Only then repeat the frozen coupled nominal/physical-equivalence gates, controlled-boundary equivalence and checkpoint replay, followed by the preregistered ramp matrix.
5. Establish independent stored energy, actual hardware calibration, dynamic startup/shutdown and appropriate safety constraints separately.

The completed evidence-backed P1–P7 portfolio can be presented without claiming P8 passed. This is a bounded negative investigation and positive component-level control result, not a fully validated appliance.
