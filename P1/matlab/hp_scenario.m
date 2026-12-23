function [t,U,x0] = hp_scenario(name,dt)
% Input samples, held piecewise constant, no field data.
if nargin<2, dt=1; end
t=(0:dt:900)';
U=repmat([7,35,1,1,0,1,0,1,1,0],numel(t),1);
x0=[30,19,0,0,300,0];
switch char(name)
    case 'normal'
    case 'no_demand'
        U(:,3)=0;
    case 'invalid_sensor'
        U(t>=300,6)=0;
    case 'low_flow'
        U(t>=300,4)=0;
    case 'startup_no_flow'
        U(:,4)=0;
    case 'overtemp'
        x0(1)=56;
    case 'bias'
        U(t>=300,5)=8;
    case 'stuck'
        U(t>=300,10)=1;
    case 'reset'
        U(t>=200 & t<400,6)=0;
        U(t>=420 & t<430,7)=1;
    case 'cycling'
        U(:,2)=32+4*mod(floor(t/40),2);
    case 'cold'
        U(:,1)=-7;
    otherwise
        error('Unknown scenario %s',name);
end
end
