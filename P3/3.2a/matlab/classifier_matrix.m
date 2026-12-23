function T=classifier_matrix()
% Cartesian boundary/NaN/Inf verification; independent vector mask oracle.
[v,f,t,s,p]=ndgrid([0 1], [.299 .30 .301 NaN Inf], [328.14 328.15 328.16 NaN Inf], [2.999 3 3.001 NaN Inf], [1199999 1200000 1200001 NaN Inf]);
v=v(:);f=f(:);t=t(:);s=s(:);p=p(:);
finite=all(isfinite([f t s p]),2);
invalid=v~=1 | ~finite;
hot=~invalid & t>=328.15;
high=~invalid & ~hot & p>=1200000;
expected=double(invalid)+2*double(hot)+5*double(high);
expected_flow=double(f>=.30);expected_sh=double(s>=3);
actual=zeros(numel(v),3);
for j=1:numel(v)
    [actual(j,1),actual(j,2),actual(j,3)]=safety_classify(v(j),f(j),t(j),s(j),p(j));
end
pass=all(actual==[expected expected_flow expected_sh],2);
T=table(v,f,t,s,p,expected,expected_flow,expected_sh,actual(:,1),actual(:,2),actual(:,3),pass,'VariableNames',{'valid','flow','Tout','SH','p_high','expected_critical','expected_flow_ok','expected_sh_ok','critical','flow_ok','sh_ok','pass'});
end
