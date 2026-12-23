function [status,notes]=hp_assess(name,t,Y,p)
% Independent temporal predicates on logged outputs. No fake verdicts for
% exploratory bias/stuck/cold cases without predefined detection criteria.
status="PASS"; notes="";
cmd=Y(:,6)>0.5; fault=Y(:,5); mode=Y(:,4);
if any(~isfinite(Y),'all') || any(abs(Y(:,14))>1e-5) || any(Y(:,8)<0) || any(Y(:,10)<0)
    status="FAIL"; notes="finite/energy/nonnegative invariant"; return
end
if any(cmd & Y(:,8)<p(17)*p(14)) || any(cmd & fault>0)
    status="FAIL"; notes="compressor permitted with fault/low flow"; return
end
switch char(name)
    case 'normal'
        ok=any(cmd(t>30)) && ~any(fault);
        notes="heating starts after precheck, no fault"; 
    case 'no_demand'
        ok=~any(cmd); notes="no compressor start";
    case 'invalid_sensor'
        ok=any(cmd(t<300)) && all(~cmd(t>=300)) && all(fault(t>=300)==1);
        notes="invalid signal latches shutdown";
    case 'low_flow'
        ok=any(cmd(t<300)) && all(~cmd(t>=300)) && all(fault(t>=300)==3);
        notes="loss of flow trips heating";
    case 'startup_no_flow'
        ok=~any(cmd) && any(fault(t>=30)==3); notes="precheck timeout";
    case 'overtemp'
        ok=~any(cmd) && all(fault==2); notes="initial overtemperature";
    case 'reset'
        ok=any(cmd(t<200)) && all(~cmd(t>=200 & t<420)) && all(fault(t>=200 & t<420)==1) && any(cmd(t>450));
        notes="latch persists, reset permits later restart";
    case 'cycling'
        starts=t(diff([false;cmd])==1); stops=t(diff([false;cmd])==-1);
        ok=true;
        for k=2:numel(starts)
            prev=stops(stops<starts(k));
            if isempty(prev) || starts(k)-prev(end)<p(11), ok=false; end
        end
        ok=ok && numel(starts)>=2; notes="minimum off time; multiple starts required";
    otherwise
        status="OBSERVED"; notes="exploratory; no detection claim"; return
end
if ~ok, status="FAIL"; end
end
