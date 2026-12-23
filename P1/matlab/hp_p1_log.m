function Y=hp_p1_log(ts,t)
% Verify the sample grid; do not silently interpolate or squeeze ambiguously.
assert(isa(ts,'timeseries'),'Expected a timeseries log.');
assert(isequal(ts.Time(:),t(:)),'Logged time grid does not match scenario.');
N=numel(t); D=ts.Data;
if isequal(size(D),[N,15])
    Y=D;
elseif isequal(size(D),[15,N])
    Y=D.';
elseif isequal(size(D),[15,1,N]) || isequal(size(D),[1,15,N])
    Y=reshape(D,15,N).';
elseif isequal(size(D),[N,15,1]) || isequal(size(D),[N,1,15])
    Y=reshape(D,N,15);
else
    error('HP:P1:LogShape','Unexpected timeseries shape %s',mat2str(size(D)));
end
assert(all(isfinite(Y(:))),'Nonfinite logged samples.');
end
