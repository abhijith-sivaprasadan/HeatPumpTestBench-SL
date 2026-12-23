function check_appliance_controller()
% Test command limits, rate limit, commissioning hold, sign and anti-windup.
[r,i]=appliance_controller(7550,7994,3000,0,1,159,0,1);assert(r==3000&&i==0);
[r,i]=appliance_controller(7550,7994,3000,0,0,180,0,1);assert(r==3000&&i==0);
[r,i]=appliance_controller(7200,7369,2700,0,1,180,0,1);assert(r==2700&&i==0);
[r,i]=appliance_controller(8200,7994,3000,0,1,180,0,1);assert(r==3000&&i==0);
[r,~]=appliance_controller(7550,7994,3000,0,1,180,0,1);assert(r==2985);
[r,~]=appliance_controller(7800,7500,2800,0,1,180,0,1);assert(r==2815);
[r,i,e]=appliance_controller(308,307.9,2850,0,1,180,1,1);assert(r>=2850&&r<=2865&&e>0&&abs(i)<=250);
[r,i]=appliance_controller(7550,7500,2790,25,1,180,0,0);assert(r>=2775&&r<=2805&&i==0);
fprintf('Appliance controller: 8/8 standalone assertion groups passed.\n');
end
