function out=clFinish(old,swept,path,style)
% Auto: trace a separate closed shape, or use a crossing stroke to edit.
region=swept;
if style==1
    contact=any(old & swept,'all');
    near=norm(path(1,:)-path(end,:))<=max(2,.15*norm(max(path,[],1)-min(path,[],1)));
    if (~contact || near) && size(path,1)>=3 && polyarea(path(:,1),path(:,2))>=1
        ix=floor(min(path(:,1))):ceil(max(path(:,1)));
        iy=floor(min(path(:,2))):ceil(max(path(:,2)));
        [x,y]=meshgrid(ix,iy);
        region=false(size(old));
        region(iy,ix)=inpolygon(x,y,path(:,1),path(:,2));
    elseif ~contact && ~any(old(:))
        out=old; return
    end
end
out=clCombine(old,region,path(1,:),style);
end
