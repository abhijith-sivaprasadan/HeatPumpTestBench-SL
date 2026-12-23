function p = hp_params()
% All parameters are illustrative, SI units, not manufacturer data.
% [dt,Cwater,Croom,UAwater,UAroom,UAemitter,Qnom,etaCOP,pumpPower,fanPower,
%  minOff,minOn,precheck,flowMin,Tlimit,postrun,flowNom,deadband]
p=[1,418000,3e6,8,180,360,8000,3.5,60,90,120,60,30,0.30,55,20,0.383,1];
end
