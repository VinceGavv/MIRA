function verified=clGridCheck(d,src,sz)
assert(isequal(size(d.V),sz),'Spatial dimensions differ. Nothing added.');
verified=~isempty(d.A) && ~isempty(src.A);
if verified
    assert(max(abs(canonical(d,size(d.V))-canonical(src,sz)),[],'all')<1e-3,...
        'Orientation, origin or spacing mismatch. Nothing added.');
elseif (~isfield(d,'spacingKnown')||d.spacingKnown) && (~isfield(src,'spacingKnown')||src.spacingKnown)
    assert(max(abs(d.sp(:)-src.sp(:)))<1e-4,'Spacing mismatch. Nothing added.');
end
end
function A=canonical(d,sz)
T=eye(4); T(1:3,1:3)=0;
for k=1:3
    T(d.order(k),k)=1-2*d.rev(k);
    T(d.order(k),4)=d.rev(k)*(sz(k)-1);
end
A=d.A*T;
end
