function C=p8_compare(A,B,start,stop)
% Compare aligned nominal or continuation traces (not asynchronous solver indices).
t=(start:.05:stop)';C=struct();
for k={'Qc','SH','SC','p1','p2','CTo','ETo','cond_mass_kg','evap_mass_kg','area_applied','rpm'}
 n=k{1};x=interp1(A.t,A.(n),t);y=interp1(B.t,B.(n),t);
 C.(n)=max(abs(x-y));
end
C.ok=C.Qc<=20&&C.SH<=.2&&C.SC<=.2&&C.p1<=1000&&C.p2<=2000&&C.CTo<=.2&&C.ETo<=.2&&C.cond_mass_kg<=1e-4&&C.evap_mass_kg<=1e-4&&C.area_applied<=3e-8&&C.rpm<=1;
end
