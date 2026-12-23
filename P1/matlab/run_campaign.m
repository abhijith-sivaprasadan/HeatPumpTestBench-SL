function result=run_campaign()
% Synthetic 60-case L0 envelope, not steady state/performance validation.
root=fileparts(fileparts(mfilename('fullpath'))); p=hp_params(); row=0;
A=zeros(60,9);
for ambient=[-15 -7 2 7 12]
 for setpoint=[35 45 55]
  for load=[.25 .5 .75 1]
   [~,U,x]=hp_scenario('normal',p(1));
   U(:,1)=ambient;U(:,2)=setpoint;U(:,8)=load;
   Y=hp_simulate(U,x,p);
   heat=sum(Y(1:end-1,9))*p(1)/3.6e6;
   elec=sum(Y(1:end-1,10))*p(1)/3.6e6;
   ratio=NaN;if elec>0, ratio=heat/elec;end
   row=row+1; A(row,:)=[ambient setpoint load heat elec ratio Y(end,1) Y(end,2) max(Y(:,5))];
  end
 end
end
result=array2table(A,'VariableNames',{'ambient_C','setpoint_C','building_loss_multiplier','heating_kWh','electric_kWh','interval_COP','final_tank_C','final_room_C','max_fault_code'});
dest=fullfile(root,'results','matlab_reference');if ~isfolder(dest),mkdir(dest);end
writetable(result,fullfile(dest,'envelope.csv'));
end
