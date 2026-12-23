function r=hx_rating(c,h,T)
% Steady counterflow rating: exact segment integral for piecewise linear T(h).
% Units SI. Fixed pressure only. No mass inventory or pressure-loss model.
h=h(:);T=T(:);
assert(numel(h)==numel(T)&&all(diff(h)>0)&&all(diff(T)>=-1e-8),'Invalid property table');
assert(ismember(string(c.name),["condenser","evaporator"]),'Unknown component');
s=1;if string(c.name)=="condenser",s=-1;end
assert(all(isfinite([c.hin,c.mr,c.mw,c.tw,c.ua]))&&min([c.mr,c.mw,c.tw,c.ua])>0&&c.hin>=h(1)&&c.hin<=h(end),'Invalid input domain');
C=c.mw*4180;x=(h-c.hin)*c.mr/s;x=sort(x(x>0));assert(~isempty(x),'No property interval');
[p0,~]=at(0);assert(p0>.5,'Inlet approach below 0.5 K');
lo=0;hi=x(end);
for k=1:60
    m=(lo+hi)/2;[pin,~]=at(m);
    if pin>=.5,lo=m;else,hi=m;end
end
bound=lo;[~,u]=at(bound);assert(u>=c.ua,'UA outside admissible property/pinch domain');
lo=0;hi=bound;
for k=1:60
    m=(lo+hi)/2;[~,u]=at(m);
    if u<c.ua,lo=m;else,hi=m;end
end
Q=(lo+hi)/2;[pin,u,tr,w,q]=at(Q);hout=c.hin+s*Q/c.mr;wo=w(1);
assert(wo>=275.15&&wo<=350,'Water outlet domain');
r=struct('Q_W',Q,'Tr_K',tr(end),'Tw_K',wo,'pinch_K',pin,'UA_WK',u,'balance_W',c.mr*s*(hout-c.hin)+s*C*(wo-c.tw),'q_W',q,'Tr_profile',tr,'Tw_profile',w);
    function [pin,u,tr,w,q]=at(Q)
        q=[0;x(x<Q);Q];
        hs=c.hin+s*q/c.mr;
        % Guard only floating-point roundoff at table limits.
        assert(all(hs>=h(1)-1e-7&hs<=h(end)+1e-7),'Property extrapolation');
        tr=interp1(h,T,min(max(hs,h(1)),h(end)),'linear');
        w=c.tw-s*(Q-q)/C;d=s*(w-tr);pin=min(d);
        if pin<=0,u=Inf;return;end
        z=diff(d)./d(1:end-1);f=ones(size(z));i=abs(z)>1e-8;
        f(i)=log1p(z(i))./z(i);f(~i)=1-z(~i)/2+z(~i).^2/3;
        u=sum(diff(q).*f./d(1:end-1));
    end
end
