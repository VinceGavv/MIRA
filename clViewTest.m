function clViewTest
v=reshape(1:210,[5 6 7]); xyz=[4 3 6]; ref=v(3,4,6);
map=[1 2 3;2 3 1;1 3 2];
for j=1:3
    q=xyz(map(j,:));
    [a,subs,order]=clPlane(v,j,q(3));
    assert(a(q(2),q(1))==ref);
    mask=false(size(v)); pick=false(size(a)); pick(q(2),q(1))=true;
    mask(subs{:})=ipermute(pick,order);
    assert(nnz(mask)==1 && mask(3,4,6));
    [slab,subs,order]=clPlane(v,j,2:4);
    assert(isequal(ipermute(slab,order),v(subs{:})));
end
d.V=v; d.huMap=[]; [raw,hu]=clProbe(d,xyz);
assert(raw==ref && isnan(hu));
d.huMap=[2 -900]; [~,hu]=clProbe(d,xyz);
assert(hu==2*ref-900);
d.order=1:3; d.rev=[false false true]; d.dicomScale=[ones(7,1) -(1:7)'];
[raw,hu]=clProbe(d,xyz); assert(hu==ref && raw==ref+2);
disp('PASS   Three planes, mask writeback and intensity calibration');
end
