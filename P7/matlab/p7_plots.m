function p7_plots(R,folder)
out=fullfile(folder,'figures');mkdir(out);
B=R(R.group=="factorial",:);names=["nominal","cold","approach","lowflow"];
fields={'min_SH_K','min_pinchE_K','mean_Qc_W','shaft_COP','initial_inventory_kg','inventory_span_kg'};
labels={'Minimum SH (K)','Minimum evaporator approach (K)','Hold capacity (W)','Hold shaft COP','Initial modeled HX mass (kg)','Modeled HX mass span (kg)'};
for k=1:numel(fields)
 f=figure('Visible','off','Position',[40 40 1100 700]);c=onCleanup(@()close(f));tiledlayout(2,2);
 for name=names
  nexttile;hold on;grid on;D=B(B.boundary==name,:);
  for init=[0,1]
   X=D(D.water_init==init,:);[~,ix]=sort(X.gain_initial);X=X(ix,:);
   plot(X.gain_initial,X.(fields{k}),'o-','DisplayName',sprintf('Water init %d',init));
   bad=X.status~="PASS";scatter(X.gain_initial(bad),X.(fields{k})(bad),60,'x','MarkerEdgeColor','r','HandleVisibility','off');
  end
  if k==1,yline(3,'--','HandleVisibility','off');elseif k==2,yline(0,'--','HandleVisibility','off');elseif k==6,yline(1e-6,'--','HandleVisibility','off');end
  xlabel('Initial area multiplier');ylabel(labels{k});title(name);legend('Location','best');
 end
 sgtitle([labels{k} ' | red x = nonpass; no interpolation between boundaries']);
 exportgraphics(f,fullfile(out,sprintf('factorial_%02d.png',k)),'Resolution',150);clear c
end
% Early traces for direct contrasts; preserve any unfavorable result.
for name=names
 f=figure('Visible','off','Position',[40 40 1150 700]);c=onCleanup(@()close(f));tiledlayout(2,2);
 ax=gobjects(4,1);for j=1:4,ax(j)=nexttile;hold(ax(j),'on');grid(ax(j),'on');end
 D=B(B.boundary==name,:);
 for j=1:height(D)
  p=fullfile(folder,char(D.case_id(j)),'trace.csv');if ~isfile(p),continue,end;T=readtable(p);T=T(T.t<=60,:);
  label=sprintf('i%d / %.2f',D.water_init(j),D.gain_initial(j));
  plot(ax(1),T.t,T.SH,'DisplayName',label);plot(ax(2),T.t,T.pinchE,'DisplayName',label);
  plot(ax(3),T.t,1e6*T.area_applied,'DisplayName',label);plot(ax(4),T.t,T.cond_mass_kg+T.evap_mass_kg,'DisplayName',label);
 end
 ylabel(ax(1),'SH (K)');yline(ax(1),3,'--','HandleVisibility','off');ylabel(ax(2),'Evaporator approach (K)');yline(ax(2),0,'--','HandleVisibility','off');
 ylabel(ax(3),'Applied area (mm^2)');ylabel(ax(4),'Modeled HX mass (kg)');
 for j=1:4,xlabel(ax(j),'Time (s)');legend(ax(j),'Location','best');end
 sgtitle("Early transient: "+name+" | i0 inherited, i1 explicit water targets");
 exportgraphics(f,fullfile(out,char(name+"_transient.png")),'Resolution',150);clear c
end
end
