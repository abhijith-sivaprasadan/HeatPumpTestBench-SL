function [cases,meta]=p5_cases()
% Frozen new test fixtures. No oracle computed from controller implementation.
t=(0:400)';N=numel(t);base=[t,ones(N,1),zeros(N,1),ones(N,1),.383*ones(N,1),308.15*ones(N,1),5.454*ones(N,1),1.02e6*ones(N,1),t];
nom=[0 0 0;120 1 0;150 2 0];
cases=struct('name',{},'stim',{},'expected',{});meta=table();
states={'standby','precheck','heating','postrun'};
times=[120 150 180 220];prefix={[0 0 0],[0 0 0;120 1 0],nom,[nom;200 4 0]};
% Single-tick critical fault coincident with state boundary or active demand.
% Cross independently with demand, low flow and low superheat (96 cases).
for st=1:4
 for fault=[1 2 5]
  for demand=0:1
   for lowflow=0:1
    for lowsh=0:1
     a=base;if st==4,a(t>=200,2)=0;end
     evt=times(st);ix=t==evt;a(ix,2)=demand;
     if lowflow,a(ix,5)=.299;end
     if lowsh,a(ix,7)=2.999;end
     if fault==1,a(ix,4)=0;elseif fault==2,a(ix,6)=328.15;else,a(ix,8)=1200000;end
     name=sprintf('collision_%s_f%d_d%d_lf%d_ls%d',states{st},fault,demand,lowflow,lowsh);
     append(name,a,[prefix{st};evt 3 fault],"priority_collision",evt,0,0);
    end
   end
  end
 end
end
% Noncritical transitions: cancel before flow timeout (both flow states).
for lowflow=0:1
 a=base;a(t>=150,2)=0;if lowflow,a(t>=150,5)=.299;end
 append(sprintf('cancel_at_expiry_lf%d',lowflow),a,[0 0 0;120 1 0;150 0 0],"timing_boundary",150,0,0);
end
a=base;a(t<150,5)=.299;a(t>=150,5)=.30;
append('flow_recovery_at_expiry',a,nom,"timing_boundary",150,0,0);
% Design limitation: Precheck does not inhibit entry for low SH; next tick trips.
a=base;a(t>=149,7)=2.999;
append('precheck_low_SH_entry',a,[nom;151 3 6],"known_one_tick_exposure",149,7,2.999);
for ls=0:1
 a=base;a(t>=180,2)=0;a(t>=180,5)=.299;if ls,a(t>=180,7)=2.999;end
 append(sprintf('flow_loss_vs_demand_ls%d',ls),a,[nom;180 3 3],"priority_collision",180,0,0);
end
a=base;a(t>=180,2)=0;a(t>=180,7)=2.999;
append('low_SH_vs_demand',a,[nom;180 3 6],"priority_collision",180,0,0);
a=base;a(t>=180,2)=0;
append('demand_only_postrun',a,[nom;180 4 0;200 0 0],"timing_boundary",180,0,0);
% Synthetic sensor truth versus stuck-normal measurement, not plant simulations.
% Blind spots must remain visible; diagnostic flag is a separate external input.
channels=[5 6 7 8];hazard=[.299 328.15 2.999 1200000];sensor={'flow','Tout','SH','pressure'};
for k=1:4
 a=base;append(['stuck_normal_' sensor{k}],a,nom,"known_blind_spot",180,channels(k),hazard(k));
 a(t>=190,4)=0;append(['stuck_flagged_' sensor{k}],a,[nom;190 3 1],"external_diagnostic",180,channels(k),hazard(k));
end
assert(numel(cases)==112);
 function append(name,a,changes,kind,evt,col,val)
  md=zeros(N,1);ft=zeros(N,1);
  for q=1:size(changes,1),ix=t>=changes(q,1);md(ix)=changes(q,2);ft(ix)=changes(q,3);end
  cases(end+1)=struct('name',name,'stim',a,'expected',[t,md,double(md==2),double(ismember(md,[1 2 4])),ft]);
  meta=[meta;table(string(name),string(kind),evt,col,val,'VariableNames',{'case_id','kind','event_s','truth_column','truth_value'})];
 end
end
