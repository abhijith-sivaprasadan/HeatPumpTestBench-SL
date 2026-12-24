# P8 isolated evaporator diagnostic 01 — formulation-sensitive residual

Four 120 s isolated native evaporator runs on MATLAB R2024b, zero runtime warnings or errors. Frozen P2.5b source checksum and planned property modes verified. A 1 K lower fixed water inlet produces a ~0.457 K outlet change in all cases. Independent event-aware native port and external sensor mass balances have identical peak and final residuals at recorded precision. The external sensors are independent logged channels within the same simulation, not hardware measurements.

| Configuration | Peak residual (mg), both balances | Gate (1 mg) |
|---|---:|---|
| Original water tables, base | 9.242414 | FAIL |
| Original water tables, refined | 9.238802 | FAIL |
| Analytical reference density, base | 0.020197 | PASS |
| Analytical reference density, refined | 0.022857 | PASS |

![Isolated mass balance and modeled storage change](isolation_diagnostic.png)

The refined analytical control reduces peak residual by 99.7526% (~404-fold). This shows that the discrepancy can be reproduced without the coupled cycle, and that it is sensitive to the TL property formulation rather than sensor reconstruction alone. It does not uniquely identify the native implementation defect. The original property model shows almost no solver sensitivity. Crucially the analytical control changes the physical density response: refined stored mass change 143.804 mg versus 43.917 mg for original tables, and final outlet density 1001.037 kg/m³ versus 999.798 kg/m³. Near-identical outlet temperature is insufficient to establish physical equivalence. Do not promote the analytical reference-density model as realistic water or a fix of the full appliance.

[Audit](isolation_audit.json), [comparisons](comparison.csv), [extracted contracts](contracts.json), [original case records](cases.csv). The 1 s trace is derived from full native logs for presentation only. The original uploaded ZIP is retained separately with file/member SHA-256 hashes. Independent analysis can be repeated with P8/tl_isolation/audit_isolation.py.

**Disposition:** P8 diagnostic programme closed with the coupled continuation still unqualified. The locked 1 mg criterion stands. No controlled boundary, checkpoint or disturbance ramp was attempted. Future work: obtain independently defensible cold-water density and derivative functions, verify consistency and property accuracy over the application range, reproduce the isolated test, then requalify the coupled nominal anchor before running any continuation. No hardware validation, certified safety, physical charge, or independent stored-energy claim.
