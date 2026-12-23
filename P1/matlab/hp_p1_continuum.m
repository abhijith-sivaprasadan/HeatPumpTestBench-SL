function study=hp_p1_continuum()
% Independent exact affine heat balance in a fixed continuously heating regime.
p=hp_params(); Cw=p(2); Cr=p(3); Uw=p(4); Ur=p(5); Ue=p(6); q=p(7);
A=[-(Uw+Ue)/Cw,Ue/Cw; Ue/Cr,-(Ue+Ur)/Cr]; b=[(q+Uw*20)/Cw;Ur*7/Cr];
steady=-(A\b); exact=steady+expm(A*900)*([30;19]-steady);
dt=[4;2;1;.5;.25;.125]; temp=zeros(6,2); err=zeros(6,1); order=nan(6,1);
for k=1:6
    pp=p; pp(1)=dt(k); N=round(900/dt(k))+1;
    U=repmat([7,53,1,1,0,1,0,1,1,0],N,1); x=[30,19,2,0,0,0];
    Y=hp_simulate(U,x,pp);
    assert(all(Y(:,6)==1) && all(Y(:,1)>Y(:,2)),'Linear-regime assumptions violated.');
    temp(k,:)=Y(end,1:2); err(k)=max(abs(temp(k,:)-exact.'));
    if k>1, order(k)=log2(err(k-1)/err(k)); end
end
assert(all(order(2:end)>.98 & order(2:end)<1.03) && err(3)<.02,'Continuum convergence failed');
study=table(dt,temp(:,1),temp(:,2),repmat(exact(1),6,1),repmat(exact(2),6,1),err,order, ...
 'VariableNames',{'dt_s','tank_C','room_C','exact_tank_C','exact_room_C','max_error_K','observed_order'});
end
