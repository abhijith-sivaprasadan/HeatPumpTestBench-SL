function p6_plots(R,folder)
% No extrapolation: each physical map cell is an executed design point.
out=fullfile(folder,'figures');mkdir(out);
fields={'shaft_COP','mean_Qc_W','mean_pressure_ratio','mean_SH_K','mean_SC_K','mean_discharge_K','mean_area_m2','min_SH_K'};
labels={'Shaft COP','Heating capacity (W)','Pressure ratio','Hold superheat (K)','Hold subcooling (K)','Discharge temperature (K)','Valve effective area (m^2)','Whole-run minimum SH (K)'};
base=R(R.group=="temperature",:);
for k=1:numel(fields)
 f=figure('Visible','off','Position',[50 50 1250 460]);c=onCleanup(@()close(f));tiledlayout(1,3,'TileSpacing','compact','Padding','compact');
 g=base.(fields{k});g=g(base.status=="PASS" & isfinite(g));
 if isempty(g),lims=[0 1];else,lims=[min(g),max(g)];if lims(1)==lims(2),lims=lims+[-1 1]*max(abs(lims(1))*.01,1e-12);end,end
 for rpm=[2700 2850 3000]
  nexttile;D=base(base.rpm==rpm,:);draw_grid(D,'sink_delta_K','source_delta_K',[-2 0 2],fields{k},lims);title(sprintf('%d rpm',rpm));xlabel('Sink inlet offset (K)');ylabel('Source inlet offset (K)');
 end
 sgtitle([labels{k} ' | only PASS points colored; X=flagged, E=error, blank=not run']);exportgraphics(f,fullfile(out,sprintf('temperature_%02d_%s.png',k,fields{k})),'Resolution',150);clear c
end
% Flow factorial includes nominal midpoint from temperature-grid campaign.
D=[R(R.group=="flow",:);base(base.case_id=="T_2850_z_z",:)];
f=figure('Visible','off','Position',[50 50 1100 800]);c=onCleanup(@()close(f));tiledlayout(2,2);
for k=[1 2 4 8]
 nexttile;g=D.(fields{k});g=g(D.status=="PASS" & isfinite(g));if isempty(g),lims=[0 1];else,lims=[min(g),max(g)];if lims(1)==lims(2),lims=lims+[-1 1]*max(abs(lims(1))*.01,1e-12);end,end
 draw_grid(D,'cond_flow_factor','evap_flow_factor',[.9 1 1.1],fields{k},lims);title(labels{k});xlabel('Condenser flow multiplier');ylabel('Evaporator flow multiplier');
end
sgtitle('Water-flow sensitivity at 2850 rpm | X=flagged, E=error, blank=not run');exportgraphics(f,fullfile(out,'water_flow_maps.png'),'Resolution',150);clear c
% Show full-run/endpoint distinction by case, including nonqualifying cases.
f=figure('Visible','off','Position',[50 50 1250 700]);c=onCleanup(@()close(f));tiledlayout(2,1);
nexttile;bar(R.min_SH_K);hold on;yline(3,'r--');ylabel('Min whole-run SH (K)');set(gca,'XTick',1:height(R),'XTickLabel',R.case_id,'TickLabelInterpreter','none','XTickLabelRotation',90);
nexttile;bar([double(R.full_physical),double(R.endpoint_physical),double(R.digital),double(R.settled),double(R.boundary_ok)],'grouped');legend('Physical full','Physical final','Digital','Settled','Boundary','Location','eastoutside');set(gca,'XTick',1:height(R),'XTickLabel',R.case_id,'TickLabelInterpreter','none','XTickLabelRotation',90);ylim([0 1.1]);sgtitle('Screen breakdown (error rows use false; see cases.csv)');exportgraphics(f,fullfile(out,'screen_breakdown.png'),'Resolution',150);clear c
% Native response comparisons on actual executed traces, not fabricated points.
f=figure('Visible','off','Position',[50 50 1100 760]);c=onCleanup(@()close(f));tiledlayout(2,2);
keys=["T_3000_z_z","T_2850_z_z","T_2850_p2_z","T_2850_z_m2"];ax=gobjects(4,1);
for j=1:4,ax(j)=nexttile;hold(ax(j),'on');grid(ax(j),'on');end
for key=keys
 p=fullfile(folder,char(key),'trace.csv');if ~isfile(p),continue,end;T=readtable(p);
 plot(ax(1),T.t,T.Qc/1000,'DisplayName',key);plot(ax(2),T.t,T.SH,'DisplayName',key);plot(ax(3),T.t,T.rpm,'DisplayName',key);plot(ax(4),T.t,T.p2./T.p1,'DisplayName',key);
end
ylabel(ax(1),'Capacity (kW)');ylabel(ax(2),'Superheat (K)');yline(ax(2),3,'r--','HandleVisibility','off');ylabel(ax(3),'Shaft speed (rpm)');ylabel(ax(4),'Pressure ratio');
for j=1:4,xlabel(ax(j),'Time (s)');legend(ax(j),'Interpreter','none','Location','best');end
sgtitle('Actual transient traces, including nonqualifying cases when available');exportgraphics(f,fullfile(out,'native_transients.png'),'Resolution',150);clear c
% Numeric comparison deltas; no fabricated values for incomplete runs.
D=R(ismember(R.group,["tight","long"]),:);delta=nan(height(D),3);
for j=1:height(D)
 p=R(R.case_id==D.parent(j),:);if height(p)~=1||p.status=="ERROR"||D.status(j)=="ERROR",continue,end
 delta(j,:)=[abs(D.mean_Qc_W(j)-p.mean_Qc_W),abs(D.shaft_COP(j)-p.shaft_COP),abs(D.mean_SH_K(j)-p.mean_SH_K)];
end
if ~isempty(D)
 f=figure('Visible','off','Position',[50 50 1200 480]);c=onCleanup(@()close(f));tiledlayout(1,3);
 units={'Capacity (W)','Shaft COP','Hold SH (K)'};lim=[20 .02 .2];
 for j=1:3,nexttile;bar(delta(:,j));yline(lim(j),'r--');ylabel(units{j});xticks(1:height(D));xticklabels(D.case_id);set(gca,'TickLabelInterpreter','none','XTickLabelRotation',90);end
 sgtitle('Absolute repeat differences | missing bars = incomplete comparison');exportgraphics(f,fullfile(out,'repeatability.png'),'Resolution',150);clear c
end

end
function draw_grid(D,xname,yname,levels,field,lims)
% Paint only discrete executed PASS values. Annotate non-pass instead of interpolation.
M=nan(3);hold on
for j=1:height(D)
 [~,x]=min(abs(levels-D.(xname)(j)));[~,y]=min(abs(levels-D.(yname)(j)));
 if D.status(j)=="PASS",M(y,x)=D.(field)(j);end
end
im=imagesc(1:3,1:3,M);set(im,'AlphaData',isfinite(M));set(gca,'YDir','normal','Color',[.91 .93 .94]);clim(lims);colorbar;axis square;xlim([.5 3.5]);ylim([.5 3.5]);xticks(1:3);yticks(1:3);xticklabels(string(levels));yticklabels(string(levels));
for j=1:height(D)
 [~,x]=min(abs(levels-D.(xname)(j)));[~,y]=min(abs(levels-D.(yname)(j)));
 if D.status(j)=="PASS",txt=sprintf('%.3g',D.(field)(j));elseif D.status(j)=="FLAGGED",txt='X';else,txt='E';end
 text(x,y,txt,'HorizontalAlignment','center','FontWeight','bold','BackgroundColor','w','Margin',1);
end
end
