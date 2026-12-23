function Y=hp_simulate(U,x0,p)
Y=zeros(size(U,1),15); x=x0;
for k=1:size(U,1)
    [x,Y(k,:)]=hp_step(x,U(k,:),p);
end
end
