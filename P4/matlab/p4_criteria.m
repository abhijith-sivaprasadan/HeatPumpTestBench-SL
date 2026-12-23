function p4_criteria(test,m,kind,j,negative,name)
% True Test Manager custom criteria against independent fixture or fixed limits.
if bdIsLoaded(m),modelFile=get_param(m,'FileName');else,modelFile=which([m '.slx']);end
 assert(~isempty(modelFile),'Cannot locate test model');folder=fileparts(modelFile);f=load(fullfile(folder,'fixtures.mat'));
s=test.sltest_simout;if iscell(s),assert(numel(s)==1);s=s{1};end
ds=s.get('logsout');assert(isa(ds,'Simulink.SimulationData.Dataset'),'Missing logged signals');
warnings=numel(s.SimulationMetadata.ExecutionInfo.WarningDiagnostics);
if strcmp(kind,'supervisor')
 a=f.cases(j);t=a.expected(:,1);Y=NaN(numel(t),4);names={'mode','permit','pump','fault'};
 for k=1:4
  ts=ds.getElement(names{k}).Values; [tt,ix]=unique(ts.Time(:),'last');v=ts.Data(:);
  assert(isequal(tt,t)&&numel(v)==numel(ts.Time)&&all(isfinite(v)),'Incomplete supervisor output');
  Y(:,k)=v(ix);
 end
 ts=ds.getElement('stimulus_actual').Values;
 [tt,ix]=unique(ts.Time(:),'last');v=ts.Data;
 % Timeseries can use time-first or time-last storage.
 v=squeeze(v);if size(v,1)~=numel(ts.Time)&&size(v,2)==numel(ts.Time),v=v.';end
 input_ok=isequal(tt,t)&&size(v,1)==numel(ts.Time)&&size(v,2)==8&&isequal(v(ix,:),a.stim(:,2:9));
 assert(isequal(tt,t)&&size(v,2)==8&&size(v,1)==numel(ts.Time),'Malformed stimulus logging');
 observed=v(ix,:);
 E=a.expected(:,2:5);if negative,E(t==150,2)=1-E(t==150,2);end
 delta=any(Y~=E,2);mismatch_rows=nnz(delta);first_mismatch_s=NaN;if any(delta),first_mismatch_s=t(find(delta,1));end
 writetable(array2table([a.stim,observed,E,Y], 'VariableNames',{'t','demand','reset','valid','flow','Tout','SH','p_high','now_s','actual_demand','actual_reset','actual_valid','actual_flow','actual_Tout','actual_SH','actual_p_high','actual_now_s','expect_mode','expect_permit','expect_pump','expect_fault','mode','permit','pump','fault'}),fullfile(folder,[name '_trace.csv']));
 writetable(table(mismatch_rows,first_mismatch_s,input_ok,warnings),fullfile(folder,[name '_metrics.csv']));
 test.verifyTrue(input_ok,'Stimulus matches frozen input at every tick');
 test.verifyEqual(warnings,0,'No simulation warnings');
 test.verifyEqual(Y,E,'Exact mode, permit, pump and fault at every 1 s tick');
else
 d=f.plan(j,:);names=p4_configure('names');t=(0:.02:320)';
 for k=1:numel(names),ts=ds.getElement(names{k}).Values;t=[t;ts.Time(:)];end
 t=unique(t(t>=0&t<=320));T=table(t);
 for k=1:numel(names)
  n=names{k};method='linear';if startsWith(n,'sv_')||startsWith(n,'app_')||strcmp(n,'area_command'),method='previous';end
  T.(n)=sample(ds,n,t,method);
 end
 T.rpm=T.omega*60/(2*pi);T.Qc=T.Cfo-T.Cfi;T.Qe=T.Efi-T.Efo;T.shaft=T.omega.*T.torque;
 T.SH=T.T1-interp1(f.sat.p_Pa,f.sat.T_sat_K,T.p1);T.SC=interp1(f.sat.p_Pa,f.sat.T_sat_K,T.p3)-T.T3;
 T.pinchC=min(T.T2-T.CTo,T.T3-T.CTi);T.pinchE=min(T.ETi-T.T1,T.ETo-T.T4);
 tt=(0:320)';rpm=sample(ds,'sv_applied',tt,'previous');md=zeros(size(tt));md(tt>=120)=1;md(tt>=150)=2;
 intended=d.ref1*ones(size(tt));intended(tt>=230)=d.ref2;
 max_ramp=max(abs(diff(rpm)));min_rpm=min(rpm);max_rpm=max(rpm);end_rpm=rpm(end);end_I=T.app_i(end);
 digital=all(sample(ds,'sv_mode',tt,'previous')==md & sample(ds,'sv_fault',tt,'previous')==0 & sample(ds,'sv_permit',tt,'previous')==double(md==2) & sample(ds,'sv_pump',tt,'previous')==double(ismember(md,[1 2]))) ...
  && max_ramp<=15+1e-6 && min_rpm>=2700-1e-6 && max_rpm<=3000+1e-6 && max(abs(sample(ds,'omega',tt,'linear')*60/(2*pi)-rpm))<=1 && all(rpm(tt<=160)==3000) && all(sample(ds,'app_ref',tt,'previous')==intended);
 min_SH_K=min(T.SH);min_SC_K=min(T.SC);min_pinchC_K=min(T.pinchC);min_pinchE_K=min(T.pinchE);
 physical=all(isfinite(T.SH)&isfinite(T.SC)) && min_SH_K>=3 && min_SC_K>0 && min_pinchC_K>0 && min_pinchE_K>0 && all(T.m1>0 & T.m2>0 & T.m3>0 & T.m4>0) && warnings==0;
 actual=T.Qc;tol=75;if d.kind==1,actual=T.CTo;tol=.05;end
 MAE_first=avg(t,abs(actual-d.ref1),215,225);MAE_second=avg(t,abs(actual-d.ref2),305,315);
 mean_Qc_W=avg(t,T.Qc,305,315);shaft_COP=mean_Qc_W/avg(t,T.shaft,305,315);
 assessment_kind="tracking";assessment=MAE_first<=tol && MAE_second<=tol;
 if d.case_id=="capacity_unreachable",assessment_kind="expected_shortfall";assessment=abs(end_rpm-2700)<=1 && abs(end_I)<=250 && MAE_second>75;end
 if d.feedback==0,assessment_kind="reference_only";assessment=isfinite(MAE_first)&&isfinite(MAE_second);end
 case_id=d.case_id;
 writetable(T,fullfile(folder,[name '_trace.csv']));
 writetable(table(case_id,assessment_kind,physical,digital,assessment,warnings,MAE_first,MAE_second,min_SH_K,min_SC_K,min_pinchC_K,min_pinchE_K,max_ramp,min_rpm,max_rpm,end_rpm,end_I,mean_Qc_W,shaft_COP),fullfile(folder,[name '_metrics.csv']));
 test.verifyTrue(digital,'P3.3 digital supervisor, target, rate and speed limits');
 test.verifyTrue(physical,'P3.3 thermal, flow and warning screens');
 test.verifyTrue(assessment,char("P3.3 "+assessment_kind));
end
end
function x=sample(ds,n,t,method)
ts=ds.getElement(n).Values;tt=ts.Time(:);v=ts.Data(:);
assert(numel(tt)==numel(v)&&all(isfinite(v))&&tt(1)<=1e-7&&tt(end)>=t(end)-1e-7,['Incomplete ' n]);
[tt,ix]=unique(tt,'last');v=v(ix);x=interp1(tt,v,min(max(t,tt(1)),tt(end)),method);
end
function y=avg(t,x,a,b)
ii=t>a&t<b;tt=[a;t(ii);b];xx=interp1(t,x,tt);y=trapz(tt,xx)/(b-a);
end
