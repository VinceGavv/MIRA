function MIRAPairedTest
% Synthetic handles with overlapping masks and a bit above double precision.
file=[tempname '.mat']; cleanup=onCleanup(@()delete(file)); %#ok<NASGU>
handles.image4d=reshape(single(1:1200),[4 5 6 10]);
handles.image=handles.image4d(:,:,:,7); handles.mask4d=[];
m=zeros(4,5,6,'uint64'); high=bitshift(uint64(1),63);
m(1,1,2)=high; m(2,1,2)=bitor(high,uint64(1)); m(3,1,2)=uint64(1);
handles.mask_from_contours=m; save(file,'handles');
sel.name='handles'; sel.opts={'2 3 1','1 2 3','1 0 1','intensity'};
sel.pair=struct('frame',7,'mode','bits');
pr=clMat(file,sel);
assert(isequal(pr.names,{'Bit 1','Bit 64'}) && pr.data.currentFrame==7);
assert(isequal(clNative(pr.data.V,pr.data),handles.image));
assert(isequal(clNative(pr.masks{2},pr.data),bitget(m,64)~=0));
assert(nnz(pr.masks{1}&pr.masks{2})==1);
sel.pair.mode='labels'; pr=clMat(file,sel);
assert(numel(pr.masks)==3 && all(cellfun(@nnz,pr.masks)==1));
sel.pair.frame=0; pr=clMat(file,sel);
assert(isempty(pr.masks) && pr.data.currentFrame==7);
assert(isequal(clNative(pr.data.referenceMask,pr.data),m~=0));
handles.image(:)=0; pair=clPaired(handles,sel.pair); assert(isempty(pair.matches));
handles.mask_from_contours=m(:,:,1:3); rejected=false;
try
    clPaired(handles,sel.pair);
catch
    rejected=true;
end
assert(rejected);
disp('PASS   uint64 labels, overlap, alignment, static reference and mismatch checks');
end
