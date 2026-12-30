function masks=clBetween(a,b,count)
% Signed distances on a square grid. Endpoints are never modified.
assert(any(a(:)) && any(b(:)) && ~all(a(:)) && ~all(b(:)),'Invalid endpoints.');
da=bwdist(a)-bwdist(~a);
db=bwdist(b)-bwdist(~b);
masks=false(size(a,1),size(a,2),count);
for k=1:count
    masks(:,:,k)=((count+1-k)*da+k*db)<=0;
end
end
