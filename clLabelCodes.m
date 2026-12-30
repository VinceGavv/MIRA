function codes=clLabelCodes(m)
assert((isnumeric(m)||islogical(m))&&isreal(m)&&ndims(m)==3,...
    'Select a single 3D binary mask or integer label map.');
codes=zeros(0,1,'uint64');
for k=1:size(m,3)
    plane=m(:,:,k);
    if isfloat(m)
        assert(all(isfinite(plane(:))) && all(plane(:)==fix(plane(:))) && max(plane(:))<=flintmax(class(m)),...
            'Continuous or inexact values. Use Open for images.');
    end
    assert(all(plane(:)>=0),'Negative intensities are not ROI labels.');
    codes=union(codes,uint64(unique(plane(plane~=0))));
    assert(numel(codes)<=256,'Too many distinct values. This may be an image, not a mask.');
end
assert(~isempty(codes),'No nonzero mask labels found.');
assert(any(m(:)==0),'No zero background detected. Check the selected file.');
codes=codes(:);
end
