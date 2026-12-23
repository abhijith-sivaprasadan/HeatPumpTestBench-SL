function cases=supervisor_cases()
% Frozen scenario stimuli and independently specified expected state changes.
% Codes 0 standby, 1 precheck, 2 heating, 3 fault, 4 postrun.
% Stimulus columns: time,demand,reset,valid,flow,Tout,SH,p_high,now_s.
t=(0:400)';N=numel(t);base=[t,ones(N,1),zeros(N,1),ones(N,1),.383*ones(N,1),308.15*ones(N,1),5.454*ones(N,1),1.02e6*ones(N,1),t];
nom=[0 0 0;120 1 0;150 2 0];
cases=struct('name',{},'stim',{},'expected',{});
cases(end+1)=make('nominal',base,nom);
a=base;a(:,2)=0;cases(end+1)=make('no_demand',a,[0 0 0]);
a=base;a(t>=200&t<205,2)=0;cases(end+1)=make('cycling',a,[nom;200 4 0;220 0 0;320 1 0;350 2 0]);
a=base;a(:,5)=.299;cases(end+1)=make('precheck_timeout',a,[0 0 0;120 1 0;150 3 4]);
a=base;a(t>=140,5)=.30; a(t<140,5)=.299;cases(end+1)=make('flow_boundary',a,nom);
a=base;a(t>=180,5)=.299;cases(end+1)=make('flow_loss',a,[nom;180 3 3]);
a=base;a(t>=180,6)=328.15;cases(end+1)=make('over_temperature',a,[nom;180 3 2]);
a=base;a(t>=180,8)=1200000;cases(end+1)=make('over_pressure',a,[nom;180 3 5]);
a=base;a(t>=180,7)=2.999;cases(end+1)=make('low_superheat',a,[nom;180 3 6]);
a=base;a(t>=180,7)=3;cases(end+1)=make('superheat_boundary',a,nom);
a=base;a(t>=180,4)=0;cases(end+1)=make('sensor_invalid',a,[nom;180 3 1]);
a=base;a(t>=180,6)=-999;cases(end+1)=make('sensor_nan',a,[nom;180 3 1]);
a=base;a(t>=180,4)=0;a(t>=180,6)=330;a(t>=180,8)=1300000;a(t>=180,5)=0;cases(end+1)=make('simultaneous_priority',a,[nom;180 3 1]);
a=base;a(t>=180&t<210,5)=0;a(t==195,3)=1;a(t==230,3)=1;cases(end+1)=make('reset_latch',a,[nom;180 3 3;230 0 0;350 1 0;380 2 0]);
a=base;a(t>=180&t<210,5)=0;a(t>=195&t<=220,3)=1;a(t==230,3)=1;cases(end+1)=make('held_reset_rejected',a,[nom;180 3 3;230 0 0;350 1 0;380 2 0]);
a=base;a(t>=130&t<140,2)=0;cases(end+1)=make('cancel_precheck',a,[0 0 0;120 1 0;130 0 0;140 1 0;170 2 0]);
a=base;a(t>=200,2)=0;a(t>=210,6)=330;cases(end+1)=make('postrun_trip',a,[nom;200 4 0;210 3 2]);
a=base;a(t>=10,4)=0;cases(end+1)=make('standby_trip',a,[0 0 0;10 3 1]);
a=base;a(t>=130,6)=330;cases(end+1)=make('precheck_trip',a,[0 0 0;120 1 0;130 3 2]);
% Six missing fault-state decision outcomes (no change to controller).
a=base;a(t>=10,6)=328.15;cases(end+1)=make('standby_hot',a,[0 0 0;10 3 2]);
a=base;a(t>=10,8)=1200000;cases(end+1)=make('standby_pressure',a,[0 0 0;10 3 5]);
a=base;a(t>=130,4)=0;cases(end+1)=make('precheck_invalid',a,[0 0 0;120 1 0;130 3 1]);
a=base;a(t>=130,8)=1200000;cases(end+1)=make('precheck_pressure',a,[0 0 0;120 1 0;130 3 5]);
a=base;a(t>=200,2)=0;a(t>=210,4)=0;cases(end+1)=make('postrun_invalid',a,[nom;200 4 0;210 3 1]);
a=base;a(t>=200,2)=0;a(t>=210,8)=1200000;cases(end+1)=make('postrun_pressure',a,[nom;200 4 0;210 3 5]);
% Competing faults: confirm priorities independent of the invalid flag.
a=base;a(t>=180,6)=330;a(t>=180,8)=1300000;cases(end+1)=make('hot_over_pressure',a,[nom;180 3 2]);
a=base;a(t>=180,5)=0;a(t>=180,7)=2;cases(end+1)=make('flow_over_superheat',a,[nom;180 3 3]);
a=base;a(t>=180,8)=1300000;a(t>=180,5)=0;cases(end+1)=make('pressure_over_flow',a,[nom;180 3 5]);
% Reject an otherwise valid reset independently for each remaining interlock.
% Flow reset rejection is already covered by reset_latch.
for spec=[4 6 7 8]
    a=base;a(t>=180&t<190,5)=0;
    names={'reset_invalid','reset_hot','reset_low_SH','reset_pressure'};
    cols=[4 6 7 8];values=[0 330 2 1300000];i=find(cols==spec);
    a(t>=190&t<=210,spec)=values(i);a(t==200,3)=1;a(t==230,3)=1;
    cases(end+1)=make(names{i},a,[nom;180 3 3;230 0 0;350 1 0;380 2 0]);
end
% Independently exercise each nonfinite sensor input at each active state.
% Existing sensor_nan covers Heating/Tout, so exclude that duplicate.
state_names={'standby','precheck','heating','postrun'};
sensor_names={'flow','Tout','SH','pressure'};
times=[10 130 180 210];
prefix={[0 0 0],[0 0 0;120 1 0],nom,[nom;200 4 0]};
for st=1:4
    for sen=1:4
        if st==3 && sen==2,continue;end
        a=base;
        if st==4,a(t>=200,2)=0;end
        a(t>=times(st),sen+4)=-999;
        cases(end+1)=make(sprintf('nan_%s_%s',state_names{st},sensor_names{sen}),a,[prefix{st};times(st) 3 1]);
    end
end
% Nonfinite inputs must deny an otherwise fresh, safe reset edge.
for sen=1:4
    a=base;a(t>=180&t<190,5)=0;
    a(t>=190&t<=210,sen+4)=-999;
    a(t==200,3)=1;a(t==230,3)=1;
    cases(end+1)=make(sprintf('reset_nan_%s',sensor_names{sen}),a,[nom;180 3 3;230 0 0;350 1 0;380 2 0]);
end
% Reset high before the fault is not a new edge after fault; no demand after
% accepted reset gives Standby, not an automatic compressor restart.
a=base;a(t>=175&t<=220,3)=1;a(t>=180&t<210,5)=0;a(t==230,3)=1;
cases(end+1)=make('reset_held_before_fault',a,[nom;180 3 3;230 0 0;350 1 0;380 2 0]);
a=base;a(t>=180&t<210,5)=0;a(t>=200,2)=0;a(t==230,3)=1;
cases(end+1)=make('reset_no_demand',a,[nom;180 3 3;230 0 0]);
end
function c=make(name,a,changes)
t=a(:,1);mode=zeros(size(t));fault=zeros(size(t));
for k=1:size(changes,1)
  ix=t>=changes(k,1);mode(ix)=changes(k,2);fault(ix)=changes(k,3);
end
permit=double(mode==2);pump=double(ismember(mode,[1 2 4]));
c=struct('name',name,'stim',a,'expected',[t,mode,permit,pump,fault]);
end
