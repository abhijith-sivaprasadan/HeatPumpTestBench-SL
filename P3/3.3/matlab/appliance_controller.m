function [request,i_next,err,ff]=appliance_controller(ref,measurement,prev,i_prev,permit,t,kind,feedback)
% Discrete 1 s controller; kind 0=capacity [W], 1=outlet temperature [K].
% Nominal local slope from P3.2d: 2.08254 W/rpm.
% Temperature error converted to equivalent watts using nominal 1598 W/K.
if kind==1
    err=1598*(ref-measurement);
    qref=7994.288843+1598*(ref-308.146732);
else
    err=ref-measurement;
    qref=ref;
end
ff=3000+(qref-7994.288843)/2.08254;
i_next=0;
request=3000;
if t<160 || permit~=1
    return
end
lo=max(2700,prev-15); hi=min(3000,prev+15);
if feedback==1
    i_next=min(max(i_prev+.035*err,-250),250);
    raw=ff+.10*err+i_next;
    if (raw>hi && err>0) || (raw<lo && err<0)
        i_next=i_prev;
    end
    raw=ff+.10*err+i_next;
else
    raw=ff;
end
request=min(max(raw,lo),hi);
end
