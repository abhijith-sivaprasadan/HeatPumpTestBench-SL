function [ok, detail] = hp_p1_compare(A,B)
% A and B have time plus 15 signals, same order, in engineering units.
cols={'time_s','tank_C','room_C','measured_C','mode','fault','compressor','pump','flow_kg_s','heat_W','elec_W','emitter_W','tank_loss_W','building_loss_W','balance_W','off_s'};
tol=[0,1e-8,1e-8,1e-8,0,0,0,0,1e-10,1e-6,1e-6,1e-6,1e-6,1e-6,1e-5,0];
if ~isequal(size(A),size(B)) || size(A,2)~=16 || isempty(A)
    error('HP:P1:Shape','Trace dimensions are incompatible.');
end
if any(~isfinite(A(:))) || any(~isfinite(B(:)))
    error('HP:P1:Nonfinite','Trace contains NaN or Inf.');
end
d=max(abs(A-B),[],1); pass=d<=tol;
detail=table(cols',tol',d',pass','VariableNames',{'channel','absolute_tolerance','max_absolute_error','pass'});
ok=all(pass);
end
