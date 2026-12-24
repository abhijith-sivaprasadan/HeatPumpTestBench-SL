# Open qualification and validation items
- Startup/shutdown: no valid dynamic zero-speed refrigeration model; commissioning bypass and positive-speed fault derate not appliance safety logic.
- Envelope: cold-source and combined boundaries produce wet inlet; low evaporator flow consumes superheat margin. No extrapolation to winter operation, air-source frost/defrost, or different refrigerant.
- HX: fixed-pressure 102-run rating verification is separate from native dynamic HX model-form discrepancies; no hardware calibration.
- Inventory: modeled refrigerant mass consistency only; no physical charge or omitted volumes. Independent stored energy not reconstructed.
- Control: P3.3 provisional gains, fixed water boundaries, no actuator lag, no physical measurements; six-run scoped campaign passed; wider control robustness and hardware validation remain open.
- Coverage: supervisor MC/DC 15/29; P5 reconciled 14 priority-masked objectives without exclusions. Four stuck-normal blind spots and one sample of low-superheat permit at precheck expiry remain open design limitations. No claim of safety certification or comprehensive Simulink Design Verifier.
- COP: shaft-only ratio where stated; no motor/auxiliary/system efficiency claim.
- No Bosch data, specifications or affiliation. Experimental lab campaign still required with appropriate supervision and safety procedures.

- P6: 17 of 35 primary conditions flagged. All initial physical crossings occurred within 2.5 s, before the commanded speed sweep; eight flagged runs recovered endpoint physical screens, ten did not (including one tight repeat). Distinguish inherited initialization exposure from steady operating feasibility; alternative initialization and dynamic startup remain open. Negative terminal approach proxies need a resolved HX-model diagnostic, not interpretation as measured pinch.

## P7 diagnostic update

[Executed and audited P7](../evidence/host/P7/README.md): 26/26 full simulations, 3 PASS, 23 FLAGGED, no execution errors. All P6 reference and tightened comparisons matched. The low-flow case recovered with inherited initialization and -4% temporary valve area gain; the explicit water target strategy failed all 12 primary cells, and cold/approach flags persisted. No validated startup, charge or hardware claims.

## P8 diagnostic closeout

[Final investigation](P8_CLOSEOUT.md): all four isolated evaporator runs completed without warnings. Original water tables failed local mass conservation; analytical reference-density control passed both settings but had a different stored mass response. Full coupled continuation unqualified, not attempted beyond nominal anchor. No threshold relaxation or physical model promotion.
