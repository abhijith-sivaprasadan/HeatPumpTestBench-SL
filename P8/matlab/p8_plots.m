function p8_plots(R,folder)
p=fullfile(folder,'figures');mkdir(p);
% Recorded outcome and screen margins, not synthetic curves.
f=figure('Visible','off','Color','w','Position',[100 100 1400 850]);tiledlayout(2,2);
names=categorical(R.case_id,R.case_id,'Ordinal',true);
nexttile;bar(names,R.min_SH_K);yline(3,'--r','3 K');ylabel('Minimum SH (K)');grid on;title('Compressor inlet');
nexttile;bar(names,R.min_pinchE_K);yline(0,'--r');ylabel('Minimum terminal approach (K)');grid on;title('Evaporator proxy');
nexttile;bar(names,R.mean_Qc_W/1000);ylabel('Final hold capacity (kW)');grid on;
nexttile;bar(names,R.shaft_COP);ylabel('Final hold shaft COP');grid on;
exportgraphics(f,fullfile(p,'screen_summary.png'),'Resolution',150);close(f);
for family=["cold","approach","lowflow","nominal"]
 ids=R.case_id(startsWith(R.case_id,family)&R.status~="ERROR");if isempty(ids),continue;end
 f=figure('Visible','off','Color','w','Position',[100 100 1400 1000]);tl=tiledlayout(3,2);title(tl,char(family+" | P8 coupled continuation"));
 labels={'SH','pinchE','Qc','rpm','CTi','ETi'};
 units={'Superheat (K)','Evap. approach proxy (K)','Capacity (W)','Speed (rpm)','Sink inlet (K)','Source inlet (K)'};
 for q=1:numel(labels)
  nexttile;hold on
  for k=1:numel(ids)
   x=readtable(fullfile(folder,char(ids(k)),'trace.csv'));plot(x.t,x.(labels{q}),'DisplayName',ids(k));
  end
  xline(240,':k');if q==1,yline(3,'--r');elseif q==2,yline(0,'--r');end
  ylabel(units{q});xlabel('Time (s)');grid on;if q==1,legend('Location','best','Interpreter','none');end
 end
 exportgraphics(f,fullfile(p,char(family+"_response.png")),'Resolution',150);close(f);
end
f=figure('Visible','off','Color','w','Position',[100 100 1400 850]);tiledlayout(2,2);
for k=1:height(R)
 if R.status(k)=="ERROR",continue;end
 x=readtable(fullfile(folder,char(R.case_id(k)),'trace.csv'));
 nexttile(1);hold on;plot(x.t,x.cond_mass_kg,'DisplayName',R.case_id(k));ylabel('Condenser refrigerant mass (kg)');
 nexttile(2);hold on;plot(x.t,x.evap_mass_kg,'DisplayName',R.case_id(k));ylabel('Evaporator refrigerant mass (kg)');
 nexttile(3);hold on;plot(x.t,cumtrapz(x.t,x.Qe+x.shaft-x.Qc),'DisplayName',R.case_id(k));ylabel('External energy flux integral (J)');
 v=zeros(height(x),1);for a={'c_ref','c_water','e_ref','e_water'},b=a{1};v=v+x.([b '_Phi_A'])+x.([b '_Phi_B'])+x.([b '_Q']);end
 nexttile(4);hold on;plot(x.t,cumtrapz(x.t,v-x.Qe-x.shaft+x.Qc),'DisplayName',R.case_id(k));ylabel('Internal/external integral mismatch (J)');
end
for j=1:4,nexttile(j);grid on;xlabel('Time (s)');end
nexttile(1);legend('Location','best','Interpreter','none');
exportgraphics(f,fullfile(p,'storage_flux_evidence.png'),'Resolution',150);close(f);
end
