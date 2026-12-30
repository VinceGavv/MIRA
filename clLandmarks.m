function result=clLandmarks(pts,d)
% pts.xyz is one-based display [column row slice].
result=struct('name',{},'indexIJK',{},'rasMM',{});
for k=1:numel(pts)
    q=pts(k).xyz([2 1 3]); sz=size(d.V);
    q(d.rev)=sz(d.rev)+1-q(d.rev);
    ijk=zeros(1,3); ijk(d.order)=q;
    ras=[];
    if ~isempty(d.A)
        world=d.A*[ijk(:)-1;1]; ras=world(1:3)';
    end
    result(k)=struct('name',pts(k).name,'indexIJK',ijk,'rasMM',ras);
end
end
