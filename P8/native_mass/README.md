# P8 native-log diagnostic (read-only host extraction)

**Not a qualification pass.** The 1 mg criterion is unchanged. The four recorded nominal cases have persistent TL residuals. Alternative PCHIP integration of the already merged traces reproduces those failures (see quadrature_results.csv); this does not address information lost by unique(...,'last') in the original exporter.

## Run on MATLAB R2024b Update 9

1. Extract the previously produced run_93f5856f_a00f_4ca2_ac84_01c6e83d4163.zip, if not already extracted. The selected folder must contain summary.json and the three nominal_* folders with raw.mat.
2. Extract this small diagnostic package to a new directory. Change MATLAB Current Folder to that directory containing RUN_P8_NATIVE_MASS.m.
3. Run:
   ```matlab
   run('RUN_P8_NATIVE_MASS.m')
   ```
4. When prompted choose the **extracted result run folder**, not the earlier simulation package. Upload the ZIP printed by the script. It loads existing raw MATs, checks exact SHA-256 against the retained archive, exports native timestamps and values for four volumes, preserves repeated timestamps, exports available TL port properties and child IDs. No model build or simulation is called. A failure is saved as evidence. Expect a short extraction rather than another multiminute simulation campaign; speed depends on storage and MATLAB object loading.

## Independent analysis

```sh
python -m pip install numpy pandas scipy
python test_audit_native.py
python audit_native.py PATH_TO_EXTRACTED_DIAGNOSTIC_RUN
```

The previous exporter collapsed duplicate timestamps to the last value before linear interpolation. On an event, this can incorrectly use a post-event flow over the pre-event interval. The comparator retains first (left) and last (right) values at each native knot; integrates the last value at the previous knot to the first at the next; checks both sides of every mass knot and interior extrema, and independently tests the legacy final residual against previously frozen data (1e-10 kg reproduction tolerance). All three refinements and all four volumes must pass the original 1e-6 kg threshold before considering an exporter amendment. No automatic qualification promotion. A remaining failure requires investigation of the native TL component and density derivative consistency, not gate relaxation.

The documented System-Level Condenser Evaporator (2P-TL) uses three segments for heat transfer and a common internal pressure; the TL balance involves derivatives of segment density with respect to pressure and temperature. https://www.mathworks.com/help/hydro/ref/systemlevelcondenserevaporator2ptl.html . Thermal liquid domain tables include density and derivative-property tables: https://www.mathworks.com/help/simscape/lang/thermal-liquid-domain.html . These references describe the model form; the exact R2024b implementation and internal segments are not established by this export.

Limitations: raw Simulink output objects must be deserialized using MATLAB; no MATLAB host is available during preparation. Python five synthetic tests verify constant balance, duplicate events, an actual defect, interior residual maxima and asynchronous grids. Original P8 gates and trace exporter remain unchanged. No raw MATs are redistributed.
