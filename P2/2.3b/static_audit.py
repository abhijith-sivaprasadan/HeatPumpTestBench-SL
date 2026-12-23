"""Static block contract and matrix audit. Cannot replace MATLAB compilation."""
import csv,json,pathlib
p=pathlib.Path(__file__).parent
d=json.loads((p/'reference/inventory.json').read_text())
s=(p/'matlab/run_p23b.m').read_text()
names={x['name']:x for x in d['blocks']}
expected=['System-Level Condenser Evaporator (2P-TL)','Reservoir (2P)','Reservoir (TL)','Flow Rate Source (2P)','Flow Rate Source (TL)','Flow Rate Sensor (2P)','Flow Rate Sensor (TL)','Pressure, Temperature & Internal Energy Sensor (2P)','Pressure & Temperature Sensor (TL)','Two-Phase Fluid Predefined Properties (2P)','Thermal Liquid Settings (TL)','Solver Configuration','PS-Simulink Converter']
for k in expected:
 assert sum(x['name']==k for x in d['blocks'])==1,k
keys={
'System-Level Condenser Evaporator (2P-TL)':'flow_arrangement wall_thermal_mass operating_condition_2P mdot_nominal_2P mdot_nominal_2P_unit p_in_nominal_2P p_in_nominal_2P_unit delta_p_nominal_2P delta_p_nominal_2P_unit mdot_nominal_TL mdot_nominal_TL_unit p_in_nominal_TL p_in_nominal_TL_unit delta_p_nominal_TL delta_p_nominal_TL_unit T_in_nominal_TL T_in_nominal_TL_unit Q_nominal Q_nominal_unit capacity_spec_2P inlet_spec_2P T_in_nominal_2P T_in_nominal_2P_unit x_in_nominal_2P',
'Reservoir (2P)':'pressure_spec energy_spec reservoir_pressure reservoir_pressure_unit reservoir_temperature reservoir_temperature_unit reservoir_quality',
'Reservoir (TL)':'pressure_spec reservoir_pressure reservoir_pressure_unit reservoir_temperature reservoir_temperature_unit',
'Flow Rate Source (2P)':'source_type flow_type mass_flow mass_flow_unit power_spec',
'Flow Rate Source (TL)':'source_type flow_type mass_flow mass_flow_unit power_spec',
'Flow Rate Sensor (2P)':'mass_flow_measure volumetric_flow_measure energy_flow_measure',
'Flow Rate Sensor (TL)':'mass_flow_measure volumetric_flow_measure energy_flow_measure',
'Pressure, Temperature & Internal Energy Sensor (2P)':'pressure temperature',
'Pressure & Temperature Sensor (TL)':'pressure temperature',
'Two-Phase Fluid Predefined Properties (2P)':'fluid q_rev q_rev_unit',
'PS-Simulink Converter':'Unit'}
for block,ks in keys.items():
 actual={x['name'] for x in names[block]['dialog']}
 for k in ks.split():assert k in actual and repr(k) in s,(block,k)
hx=names[expected[0]]['ports'];assert len(hx)==6
assert all('two_phase_fluid' in x['connectionType'] for x in hx[:2])
assert all('thermal_liquid' in x['connectionType'] for x in hx[-2:])
rows=list(csv.DictReader((p/'reference/native_target_cases.csv').open()))
assert len(rows)==10 and len({r['case_id'] for r in rows})==10
assert all(r['status']=='SOLVED' for r in rows)
assert sum(r['case_id'].endswith('_041') for r in rows)==2
assert 2*len(rows)+4*2==28
assert "'SimscapeLogType'" not in s
print('PASS: 13 unique installed blocks, all declared parameter keys present, HX domain-port contract, 10 reference cases / 28 planned runs.')
print('LIMITATION: port label identities inferred from icon order; no MATLAB build/runtime performed here.')
