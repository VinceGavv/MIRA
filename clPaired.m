function pair=clPaired(h,opt)
% Decode a raster mask without converting the uint64 label values to float.
% frame=0 means a static, read-only reference; it is not phase ground truth.
interactive=nargin<2;
pair=[]; m=h.mask_from_contours; v=h.image4d;
assert(isnumeric(v)&&isreal(v)&&ndims(v)==4,'Expected image4d in row, column, slice, frame order.');
sz=[size(v,1) size(v,2) size(v,3)]; nt=size(v,4);
packed=isfield(h,'contours') && isstruct(h.contours) && isa(m,'uint64');
assert((isequal(size(m),sz) || (packed && ndims(m)==4 && isequal([size(m,1) size(m,2) size(m,3)],sz))) && isreal(m) && (isnumeric(m)||islogical(m)),...
    'The mask and image4d spatial dimensions must match exactly.');
if isfloat(m)
    assert(all(isfinite(m(:))) && all(m(:)>=0) && all(m(:)==fix(m(:))) && ...
        max(m(:))<=flintmax(class(m)),'Expected nonnegative exact integer labels.');
else
    assert(all(m(:)>=0),'Expected nonnegative mask codes.');
end
assert(any(m(:)),'mask_from_contours is empty. No rasterized contour to load.');
matches=[];
if isfield(h,'image') && isnumeric(h.image) && isequal(size(h.image),sz)
    for k=1:nt
        if isequal(h.image,v(:,:,:,k)), matches(end+1)=k; end %#ok<AGROW>
    end
end
if interactive
    options={'Static overlay','Assign frame','Cancel'};
    msg=sprintf(['One 3D mask, %d image frames.\nExact matches to handles.image: %s\n' ...
        'A match does not establish which frame was annotated.\n' ...
        'Static overlay = yellow reference on every frame.\nAssign frame = edit only a verified frame.'],nt,mat2str(matches));
    answer=questdlg(msg,'Contour alignment',options{:},options{1});
    if strcmp(answer,options{1})
        opt.frame=0; opt.mode='reference';
    elseif strcmp(answer,options{2})
        def=''; if isscalar(matches), def=num2str(matches); end
        reply=inputdlg(sprintf('Verified contour frame (1 to %d)',nt),'Assign contour',1,{def});
        if isempty(reply), return; end
        opt.frame=str2double(reply{1});
        assert(isreal(opt.frame)&&isfinite(opt.frame)&&opt.frame>=1&&opt.frame<=nt&&opt.frame==fix(opt.frame),'Invalid frame.');
        opt.mode='choose';
    else
        return
    end
end
assert(isscalar(opt.frame)&&opt.frame>=0&&opt.frame<=nt&&opt.frame==fix(opt.frame),'Invalid frame.');
pair.frame=opt.frame; pair.matches=matches; pair.masks={}; pair.names={};
if opt.frame==0
    pair.reference=any(m~=0,4); pair.mode='reference'; return
end
if packed && interactive
    base=struct('V',v(:,:,:,1),'order',1:3,'rev',false(1,3));
    layer=clStructureLayer(h,base,opt.frame,nt,false);
    if isempty(layer), pair=[]; return; end
    pair.mode='bits'; pair.names=layer.names; pair.colors=layer.colors; pair.masks=layer.masks;
    return
end
% Unique native codes. Stop early for images misidentified as a label map.
codes=zeros(0,1,'uint64');
for k=1:sz(3)
    plane=m(:,:,k); values=unique(plane(plane~=0));
    codes=union(codes,uint64(values(:)));
    assert(numel(codes)<=4096,'More than 4096 codes. Check mask encoding or use Static overlay.');
end
codes=codes(:);
if strcmp(opt.mode,'choose')
    if numel(codes)==1
        opt.mode='labels';
    else
        shown=cellstr(string(codes(1:min(8,end))));
        prompt=sprintf('%d nonzero codes: %s. Choose the verified encoding.',numel(codes),strjoin(shown,', '));
        [i,ok]=listdlg('ListString',{'Static overlay only (unknown encoding)',...
            'Label IDs: one value per ROI','Bit flags: overlapping ROIs'},...
            'SelectionMode','single','ListSize',[490 125],'PromptString',prompt);
        if ~ok, pair=[]; return; end
        if i==1
            pair.frame=0; pair.reference=any(m~=0,4); pair.mode='reference'; return
        elseif i==2
            opt.mode='labels';
        else
            opt.mode='bits';
        end
    end
end
pair.mode=opt.mode;
if strcmp(opt.mode,'labels')
    ids=codes; captions=cellstr("Label "+string(ids));
elseif strcmp(opt.mode,'bits')
    ids=find(arrayfun(@(k)any(bitget(codes,k)),1:64));
    captions=cellstr("Bit "+string(ids(:)));
else
    error('Unknown encoding.');
end
pick=1:numel(ids);
if interactive && numel(ids)>1
    [pick,ok]=listdlg('ListString',captions,'SelectionMode','multiple',...
        'InitialValue',1:min(numel(ids),8),'PromptString',...
        sprintf('Choose ROIs to import (%.1f MiB per ROI)',prod(sz)/2^20));
    if ~ok || isempty(pick), pair=[]; return; end
end
for idx=reshape(pick,1,[])
    if strcmp(opt.mode,'bits')
        mask=bitand(uint64(m),bitshift(uint64(1),ids(idx)-1))~=0;
    else
        mask=m==cast(ids(idx),'like',m);
    end
    pair.masks{end+1}=mask;
    pair.names{end+1}=captions{idx};
end
end
