function [G,T]=p5_guard_audit(m)
% Enumerate binary local predicates; no exclusions, no modification to chart.
% Each row: source, destination, exact guard, ordered signed predicate indices.
% Predicates: safe, demand, timer, flow_ok, sh_ok.
spec={
'Standby','FaultLatched','critical~=0',-1;
'Standby','Precheck','(critical==0) && demand==1 && now_s>=earliest',[1 2 3];
'Precheck','FaultLatched','critical~=0',-1;
'Precheck','Standby','(critical==0) && demand==0',[1 -2];
'Precheck','Heating','(critical==0) && demand==1 && now_s-enter_t>=30 && flow_ok==1',[1 2 3 4];
'Precheck','FaultLatched','(critical==0) && demand==1 && now_s-enter_t>=30 && flow_ok==0',[1 2 3 -4];
'Heating','FaultLatched','critical~=0',-1;
'Heating','FaultLatched','(critical==0) && flow_ok==0',[1 -4];
'Heating','FaultLatched','(critical==0) && flow_ok==1 && sh_ok==0',[1 4 -5];
'Heating','Postrun','(critical==0) && flow_ok==1 && sh_ok==1 && demand==0',[1 4 5 -2];
'Postrun','FaultLatched','critical~=0',-1;
'Postrun','Standby','(critical==0) && now_s-enter_t>=20',[1 3]};
rt=sfroot;c=rt.find('-isa','Stateflow.Chart','Path',[m '/Supervisor']);assert(numel(c)==1);
% This legacy property applies only to C-action charts (MathWorks Chart API).
% MATLAB-action charts use explicit transition ordering. Check each order below.
assert(strcmp(c.ActionLanguage,'MATLAB'),'Expected frozen MATLAB-action chart');
tr=c.find('-isa','Stateflow.Transition');order=zeros(size(spec,1),1);
for j=1:size(spec,1)
 found=[];
 for k=1:numel(tr)
  if isempty(tr(k).Source)||isempty(tr(k).Destination),continue;end
  label=regexp(tr(k).LabelString,'\[(.*?)\]','tokens','once');
  if ~isempty(label)&&strcmp(tr(k).Source.Name,spec{j,1})&&strcmp(tr(k).Destination.Name,spec{j,2})&&strcmp(regexprep(label{1},'\s',''),regexprep(spec{j,3},'\s',''))
   found=[found k]; %#ok<AGROW>
  end
 end
 assert(numel(found)==1,'Cannot map frozen transition');order(j)=tr(found).ExecutionOrder;
end
G=table();T=table();
for state=["Standby","Precheck","Heating","Postrun"]
 ix=find(strcmp(spec(:,1),state));assert(isequal(order(ix),(1:numel(ix))'),'Actual transition priority differs from hypothesis');
 B=dec2bin(0:31,5)-'0';entered=true(32,1);winner=zeros(32,1);
 for j=ix'
  pred=spec{j,4};P=B(:,abs(pred));P(:,pred<0)=1-P(:,pred<0);
  reached=entered; full=all(P,2);winner(entered&full)=j;
  for k=1:numel(pred)
   test=reached & all(P(:,1:k-1),2);
   ntrue=nnz(test & P(:,k)==1);nfalse=nnz(test & P(:,k)==0);
   G=[G;table(j,state,string(spec{j,2}),string(spec{j,3}),order(j),k,pred(k),ntrue,nfalse,nfalse==0,'VariableNames',{'transition_id','source','destination','guard','execution_order','condition_index','predicate','reachable_true','reachable_false','false_masked'})]; %#ok<AGROW>
  end
  entered=entered & ~full;
 end
 T=[T;table(repmat(state,32,1),B(:,1),B(:,2),B(:,3),B(:,4),B(:,5),winner,'VariableNames',{'state','safe','demand','timer','flow','sh','winning_transition'})]; %#ok<AGROW>
end
% Hypothesis accounts for exactly the 14 baseline gaps, not automatically waived.
assert(nnz(G.false_masked)==14,'Unexpected count of priority-masked conditions');
end
