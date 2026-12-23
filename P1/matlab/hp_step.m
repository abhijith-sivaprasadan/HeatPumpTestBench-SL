function [xn,y] = hp_step(x,u,p)
%#codegen
% Explicit discrete plant and supervisory state. Simulation only.
% x = [tank C, room C, mode, elapsed s, off time s, latched fault]
% u = [ambient C, water setpoint C, demand enable, flow factor, sensor bias C,
%      sensor valid, manual reset, envelope load factor, capacity factor, stuck enable]
% y = [tank, room, sensed, mode, fault, command, pump, flow kg/s,
%      heat W, elec W, emitter W, tank loss W, building loss W, residual W, off time]
dt=p(1); T=x(1); R=x(2); state=x(3); age=x(4); off=x(5); fault=x(6);
meas=T+u(5);
if u(10)>0.5
    meas=30; % prescribed stuck-at-30 fault, not generic stuck detection
end
want=(u(3)>0.5) && meas < u(2)-p(18);
satisfied=(u(3)<0.5) || meas >= u(2)+p(18);
bad=(u(6)<0.5) || ~isfinite(meas) || meas< -10 || meas>85;
trip=0;
% Independent overtemperature observation assumed ideal, explicitly modelled.
if bad
    trip=1;
elseif T>=p(15) || meas>=p(15)
    trip=2;
elseif state==2 && u(4)<p(14)
    trip=3;
elseif state==1 && age>=p(13) && u(4)<p(14)
    trip=3;
end
next=state;
if trip~=0
    next=3; fault=trip;
elseif state==3
    if u(7)>0.5 && T<p(15)-2 && meas<p(15)-2 && u(4)>=p(14) && ~bad
        next=0; fault=0;
    end
elseif state==0
    if want && off>=p(11), next=1; end
elseif state==1
    if satisfied
        next=0;
    elseif age>=p(13) && u(4)>=p(14)
        next=2;
    end
elseif state==2
    if satisfied && age>=p(12), next=4; end
elseif state==4
    if age>=p(16), next=0; end
end
cmd=double(next==2); pump=double(next==1 || next==2 || next==4);
flow=p(17)*pump*max(0,u(4));
% Synthetic, deliberately simple capacity and COP map, bounded by construction.
cap=p(7)*min(1.25,max(0.35,1+0.025*(u(1)-7)))*max(0,u(9));
Q=cmd*cap*min(1,max(0,u(4)));
% p(8)=COP nominal, p(9)=pump power, p(10)=fan power
cop=min(6,max(1.2,p(8)+0.065*(u(1)-7)-0.055*(T-35)));
Pel=Q/cop+p(9)*pump+p(10)*cmd;
emit=p(6)*max(T-R,0)*min(1,flow/p(17));
loss=p(4)*(T-20); load=p(5)*max(0,u(8))*(R-u(1));
dT=(Q-emit-loss)/p(2); dR=(emit-load)/p(3);
Tn=T+dt*dT; Rn=R+dt*dR;
% Algebraic discrete energy bookkeeping, not independent validation.
res=(p(2)*(Tn-T)+p(3)*(Rn-R))/dt-(Q-loss-load);
if cmd>0, offn=0; else, offn=off+dt; end
if state==next, agen=age+dt; else, agen=dt; end
xn=[Tn,Rn,next,agen,offn,fault];
y=[T,R,meas,next,fault,cmd,pump,flow,Q,Pel,emit,loss,load,res,offn];
end
