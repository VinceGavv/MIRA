function clBrushTest
empty=false(101,121); s=[1 1 1]; a=[25 50]; b=[95 50];
[x,y]=meshgrid(1:121,1:101);
for r=[2 5 10]
    [sweep,disk]=clDab(empty,empty,a,a,a,r,s,2);
    assert(isequal(disk,(x-25).^2+(y-50).^2<=r^2));
    [~,band]=clDab(empty,sweep,a,a,b,r,s,2);
    expected=(x-max(25,min(95,x))).^2+(y-50).^2<=r^2;
    assert(isequal(band,expected) && nnz(band(:,55))==2*r+1);
end
[~,ellipse]=clDab(empty,empty,a,a,a,6,[2 1 1],2);
assert(isequal(ellipse,(x-25).^2+4*(y-50).^2<=36));
old=empty; old(30:65,70:110)=true;
[sweep,first]=clDab(old,empty,a,a,a,5,s,2);
assert(first(50,25) && all(first(old)));
[sweep,cut]=clDab(old,sweep,a,a,b,5,s,2);
assert(isequal(cut,old & ~sweep));
[~,grown]=clDab(old,empty,b,b,a,5,s,2);
assert(isequal(grown,old | sweep));
disp('PASS   Circular dab, continuous radius, overlap and spacing');
end
