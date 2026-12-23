function M=p8_metrics(T,d,warnings,last_warning)
% P6 screens unchanged; new schedule, equilibrium and balance checks additive.
M=p6_metrics(T,d,warnings,last_warning);
t=T.t;r=min(max((t-d.ramp_start_s)/d.ramp_duration_s,0),1);
ix=ismember(t,(0:d.stop_s)');assert(nnz(ix)==d.stop_s+1);
M.boundary_schedule_ok=all(abs(T.CTi(ix)-(303.15+r(ix)*d.sink_delta_K))<=.2 & ...
 abs(T.ETi(ix)-(285.15+r(ix)*d.source_delta_K))<=.2 & ...
 abs(T.Cmi(ix)./(.3827751196172249*(1+r(ix)*(d.cond_flow_factor-1)))-1)<=.01 & ...
 abs(T.Emi(ix)./(.3099460581274049*(1+r(ix)*(d.evap_flow_factor-1)))-1)<=.01);
% A sampled, quasi-steady state check, not an exact nonlinear root or proof of stability.
h=t>=210 & t<=240;
span=@(x)max(x(h))-min(x(h));
M.seed_Q_span_rel=span(T.Qc)/max(abs(mean(T.Qc(h))),1);
M.seed_SH_span_K=span(T.SH);
M.seed_pressure_span_rel=max([span(T.p1)/mean(T.p1(h)),span(T.p2)/mean(T.p2(h))]);
M.seed_temperature_span_K=max(arrayfun(@(i)span(T{:,i}),find(ismember(T.Properties.VariableNames,{'T1','T2','T3','T4','CTo','ETo','c_water_T_A','c_water_T_B','e_water_T_A','e_water_T_B'}))));
M.seed_u_span_Jkg=max(arrayfun(@(i)span(T{:,i}),find(endsWith(T.Properties.VariableNames,'_u_A')|endsWith(T.Properties.VariableNames,'_u_B'))));
M.seed_mass_span_kg=max([span(T.c_ref_mass),span(T.e_ref_mass),span(T.c_water_mass),span(T.e_water_mass)]);
M.seed_ok=M.seed_Q_span_rel<=.005&&M.seed_SH_span_K<=.2&&M.seed_pressure_span_rel<=.002&&M.seed_temperature_span_K<=.2&&M.seed_u_span_Jkg<=200&&M.seed_mass_span_kg<=1e-4&&all(T.SH(h)>=3&T.SC(h)>0&T.pinchC(h)>0&T.pinchE(h)>0&abs(T.rpm(h)-d.rpm)<=1);
mass=T.cond_mass_kg+T.evap_mass_kg;M.inventory_span_kg=max(mass)-min(mass);
M.inventory_ok=M.inventory_span_kg<=1e-6&&all(T.cond_mass_kg>0&T.evap_mass_kg>0);
M.local_mass_residual_kg=0;power=zeros(size(t));
for k={'c_ref','c_water','e_ref','e_water'}
 q=k{1};mass=T.([q '_mass']);md=T.([q '_mdot_A'])+T.([q '_mdot_B']);
 M.local_mass_residual_kg=max(M.local_mass_residual_kg,max(abs(mass-mass(1)-cumtrapz(t,md))));
 power=power+T.([q '_Phi_A'])+T.([q '_Phi_B'])+T.([q '_Q']);
end
external=T.Qe+T.shaft-T.Qc;
I=cumtrapz(t,external);J=cumtrapz(t,power);
M.integrated_flux_deviation_J=max(abs(I-J));
M.integrated_flux_tolerance_J=max(10,.01*max(abs(I)));
M.flux_consistent=M.integrated_flux_deviation_J<=M.integrated_flux_tolerance_J;
M.local_mass_ok=M.local_mass_residual_kg<=1e-6;
M.gain_ok=max(abs(T.area_applied(ix)./T.area_command(ix)-1))<=1e-5;
M.p6_status=M.status;
if ~all([M.boundary_schedule_ok M.seed_ok M.inventory_ok M.flux_consistent M.local_mass_ok M.gain_ok]),M.status="FLAGGED";end
end
