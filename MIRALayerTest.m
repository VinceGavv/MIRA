function MIRALayerTest
d.order=[2 3 1]; d.rev=[true false true]; d.V=zeros(10,7,8,'single');
d.A=[]; d.sp=[1 2 1]; d.spacingKnown=true;
h.image4d=zeros(8,10,7,3,'single');
h.mask_from_contours=zeros(8,10,7,2,'uint64');
h.mask_from_contours(4,5,3,1)=bitor(bitshift(uint64(1),63),uint64(1));
h.mask_from_contours(4,5,3,2)=uint64(1);
h.contours=repmat(struct('Label','','Color',[.1 .7 .9]),1,65);
h.contours(65).Label='Last';
copy=d.V; out=clStructureLayer(h,d,2,3,false,false);
assert(numel(out.masks)==3 && strcmp(out.names{3},'Last'));
assert(isequal(out.colors(1,:),[.1 .7 .9]));
for k=1:3
    a=clNative(out.masks{k},d); assert(nnz(a)==1 && a(4,5,3));
end
assert(isequal(copy,d.V));
h.landmarks={[],[7 4 5 3 1 1],[]};
out=clStructureLayer(h,d,2,3,true,false);
assert(isequal(out.points.xyz,[3 6 5]));
h=struct();
e=struct('sliceno',3,'viewdir',3,'image_num',2,'x',{{[2 8 8 2 2]}},'y',{{[2 2 6 6 2]}});
h.contours=struct('edges',e,'Label','Test','Is4D',true);
out=clStructureLayer(h,d,2,3,false,false);
a=clNative(out.masks{1},d); assert(a(4,5,3)&&~a(4,5,4));
failed=false;
try
    clStructureLayer(h,d,1,3,false,false);
catch
    failed=true;
end
assert(failed);
disp('PASS   Packed masks 1/64/65, labels, colors, landmark coordinates and phase-specific outline');
end
