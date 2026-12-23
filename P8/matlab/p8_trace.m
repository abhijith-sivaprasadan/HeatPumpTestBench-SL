function T=p8_trace(s,sat,start,stop)
% Retain all logged timestamps, plus locked uniform grid and key windows.
digital={'sv_applied','sv_mode','sv_permit','sv_fault','sv_pump','app_ref','app_request','app_i','area_command'};
continuous={'omega','torque','p1','p2','p3','T1','T2','T3','T4','CTi','CTo','ETi','ETo','Cmi','Emi','m1','m2','m3','m4','Cfi','Cfo','Efi','Efo','area_applied'};
names=[digital continuous];
t=(start:.05:stop)';for k=1:numel(names),ts=s.get(names{k});t=[t;ts.Time(:)];end
lg=s.get('simlog');
% Each entry: actual logged node, expected physical unit, exported SI multiplier.
Z={}; tags={};
for b={'Condenser','Evaporator'}
 h=b{1};short=lower(h(1));n=lg.(h);
 for side={'two_phase_fluid_1','thermal_liquid_2'}
  f=side{1};tag='ref';if strcmp(f,'thermal_liquid_2'),tag='water';end
  q=n.(f);
  for x={'mass','p','u_A','u_B','T_A','T_B','Phi_A','Phi_B','Q','mdot_A','mdot_B'}
   key=x{1};unit='kg';scale=1;
   if strcmp(key,'p'),unit='MPa';scale=1e6;elseif startsWith(key,'u_'),unit='kJ/kg';scale=1e3;elseif startsWith(key,'T_'),unit='K';elseif startsWith(key,'Phi')||strcmp(key,'Q'),unit='kW';scale=1e3;elseif startsWith(key,'mdot'),unit='kg/s';end
   Z{end+1}=series(q.(key),unit,scale,start,stop);tags{end+1}=[short '_' tag '_' key]; %#ok<AGROW>
  end
  if strcmp(tag,'ref')
   for k={'x_A','x_B','h_A','h_B'}
    u='1';scale=1;if startsWith(k{1},'h_'),u='kJ/kg';scale=1000;end
    Z{end+1}=series(q.(k{1}),u,scale,start,stop);tags{end+1}=[short '_' tag '_' k{1}]; %#ok<AGROW>
   end
  end
 end
end
for j=1:numel(Z),t=[t;Z{j}.t];end
t=unique(t(t>=start&t<=stop));assert(t(1)==start && t(end)==stop);T=table(t);
for k=1:numel(names)
 method='linear';if any(strcmp(names{k},digital)),method='previous';end
 ts=s.get(names{k});tt=ts.Time(:);x=ts.Data(:);assert(numel(tt)==numel(x));
 [tt,ix]=unique(tt,'last');assert(tt(1)<=start+1e-7&&tt(end)>=stop-1e-7);
 T.(names{k})=interp1(tt,x(ix),min(max(t,tt(1)),tt(end)),method);
end
for j=1:numel(Z)
 x=Z{j};T.(tags{j})=interp1(x.t,x.v,min(max(t,x.t(1)),x.t(end)));
end
T.cond_mass_kg=T.c_ref_mass;T.evap_mass_kg=T.e_ref_mass;
T.rpm=T.omega*60/(2*pi);T.Qc=T.Cfo-T.Cfi;T.Qe=T.Efi-T.Efo;T.shaft=T.omega.*T.torque;
T.SH=T.T1-interp1(sat.p_Pa,sat.T_sat_K,T.p1);T.SC=interp1(sat.p_Pa,sat.T_sat_K,T.p3)-T.T3;
T.pinchC=min(T.T2-T.CTo,T.T3-T.CTi);T.pinchE=min(T.ETi-T.T1,T.ETo-T.T4);
end
function S=series(node,unit,scale,start,stop)
z=node.series;assert(strcmp(char(string(z.unit)),unit),'Unexpected internal log unit');
t=z.time;t=t(:);v=z.values;v=v(:);assert(numel(t)==numel(v)&&all(isfinite(v))&&t(1)<=start+1e-7&&t(end)>=stop-1e-7);
[t,ix]=unique(t,'last');S=struct('t',t,'v',v(ix)*scale);
end
