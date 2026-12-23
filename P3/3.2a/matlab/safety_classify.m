function [critical,flow_ok,sh_ok] = safety_classify(valid,flow,Tout,SH,p_high)
%#codegen
% Pure combinational classifier; illustrative thresholds inherited from r2.
critical=0;
if valid~=1 || ~isfinite(flow) || ~isfinite(Tout) || ~isfinite(SH) || ~isfinite(p_high)
    critical=1;
elseif Tout>=328.15
    critical=2;
elseif p_high>=1200000
    critical=5;
end
flow_ok=double(flow>=.30);
sh_ok=double(SH>=3);
end
