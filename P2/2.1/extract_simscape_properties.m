% R2024b host evidence collection. Reads existing example, does not modify it.
model='TwoPhaseFluidRefrigeration'; b=[model '/R134a Properties'];
names={'p_TLU','u_sat_liq','u_sat_vap','T_liq','T_vap','v_liq','v_vap','s_liq','s_vap'};
units={'Pa','J/kg','J/kg','K','K','m^3/kg','m^3/kg','J/(kg*K)','J/(kg*K)'};
D=struct();
for k=1:numel(names)
    n=names{k}; raw=slreportgen.utils.getResolvedParamValue(b,n);
    D.(n)=value(simscape.Value(raw,get_param(b,[n '_unit'])),units{k});
    fprintf('%s: %s\n',n,mat2str(size(D.(n))));
end
p=D.p_TLU(:); targets=[0.2 0.315 0.6 1.017 1.5 2.0]*1e6; idx=zeros(size(targets));
for k=1:numel(targets), [~,idx(k)]=min(abs(p-targets(k))); end
idx=unique(idx); assert(size(D.T_liq,2)==numel(p)); assert(size(D.T_vap,2)==numel(p));
pSelected=p(idx);pSelected=pSelected(:);uL=D.u_sat_liq(idx);uV=D.u_sat_vap(idx);
TL=D.T_liq(end,idx);TV=D.T_vap(1,idx);vL=D.v_liq(end,idx);vV=D.v_vap(1,idx);sL=D.s_liq(end,idx);sV=D.s_vap(1,idx);
hL=uL(:)+pSelected.*vL(:);hV=uV(:)+pSelected.*vV(:);
S=table(pSelected,TL(:),TV(:),uL(:),uV(:),vL(:),vV(:),hL,hV,sL(:),sV(:),hV-hL,...
 'VariableNames',{'pressure_Pa','T_liq_K','T_vap_K','u_liq_Jkg','u_vap_Jkg','v_liq_m3kg','v_vap_m3kg','h_liq_Jkg','h_vap_Jkg','s_liq_JkgK','s_vap_JkgK','latent_heat_Jkg'});
disp(S);writetable(S,'P2_R134a_MATLAB_Properties.csv');fprintf('Saved to: %s\n',pwd);
