function disks=clDisks(sz,centers,radius,sp)
[xx,yy]=meshgrid(1:sz(2),1:sz(1)); disks=false([sz size(centers,1)]);
for k=1:size(centers,1)
    p=centers(k,:); r=radius./sp([2 1]);
    assert(all(p-r>=.5)&&all(p+r<=sz([2 1])+.5),'A disk extends beyond the image.');
    disks(:,:,k)=((xx-p(1))*sp(2)).^2+((yy-p(2))*sp(1)).^2<=radius^2;
    assert(nnz(disks(:,:,k))>1,'Disk contains too few pixels.');
end
end
