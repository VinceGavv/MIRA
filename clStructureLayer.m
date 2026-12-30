function layer=clStructureLayer(h,d,frame,nframes,pointsOnly,choose)
% Convert annotation data only. Do not use a source image as a new CT.
if nargin<6, choose=true; end
layer=[]; sz=size(d.V); native=zeros(1,3); native(d.order)=sz;
if isfield(h,'image4d') && ~isempty(h.image4d)
    assert(size(h.image4d,4)==nframes,'Different phase counts.');
    assert(isequal([size(h.image4d,1) size(h.image4d,2) size(h.image4d,3)],native),'Source dimensions differ.');
elseif isfield(h,'image') && ~isempty(h.image)
    assert(isequal(size(h.image),native),'Source dimensions differ.');
end
out=struct(); out.masks={}; out.names={}; out.colors=zeros(0,3);
out.points=struct('name',{},'xyz',{});
if pointsOnly
    if isfield(h,'landmark_data'), q=h.landmark_data;
    elseif isfield(h,'landmarks'), q=h.landmarks;
    else, error('No landmark_data or landmarks field.'); end
    if iscell(q)
        assert(numel(q)==1 || numel(q)==nframes,'Landmark frame count differs.');
        q=q{min(frame,numel(q))};
    end
    assert(isnumeric(q)&&~isempty(q)&&ismatrix(q)&&size(q,2)>=4,'Expected landmark rows with ID, row, column, slice.');
    for j=1:size(q,1)
        ijk=round(double(q(j,2:4))); assert(all(ijk>=1 & ijk<=native),'Landmark is out of bounds.');
        pos=ijk(d.order); pos(d.rev)=sz(d.rev)+1-pos(d.rev);
        out.points(j)=struct('name',sprintf('P%g',q(j,1)),'xyz',pos([2 1 3]));
    end
    layer=out; return
end
ctr=struct([]);
if isfield(h,'contours'), ctr=h.contours; elseif isfield(h,'contour'), ctr=h.contour; end
bits=[]; if isfield(h,'mask_from_contours'), bits=h.mask_from_contours;
elseif isfield(h,'contour_masks'), bits=h.contour_masks; end
if ~isempty(bits)
    assert(islogical(bits)||isa(bits,'uint64')||isa(bits,'uint32')||isa(bits,'uint16')||isa(bits,'uint8'),'Expected unsigned packed contours.');
    assert(ndims(bits)<=4 && isequal([size(bits,1) size(bits,2) size(bits,3)],native),'Mask dimensions differ.');
end
ids=[]; captions={}; colors=zeros(0,3); useEdge=[];
if ~isempty(bits)
    for bank=1:size(bits,4)
        word=uint64(0);
        for z=1:native(3)
            block=bits(:,:,z,bank); values=unique(block(block~=0));
            for code=reshape(values,1,[]), word=bitor(word,uint64(code)); end
        end
        ids=[ids 64*(bank-1)+find(arrayfun(@(k)bitget(word,k)>0,1:64))]; %#ok<AGROW>
    end
end
for k=1:numel(ctr)
    if isfield(ctr,'edges') && ~isempty(ctr(k).edges), ids=union(ids,k); end
end
for j=1:numel(ids)
    k=ids(j); caption=sprintf('Structure %d',k); color=[NaN NaN NaN];
    edgeOnly=isempty(bits)||ceil(k/64)>size(bits,4);
    if k<=numel(ctr)
        c=ctr(k);
        if isfield(c,'Label') && ~isempty(c.Label), caption=char(c.Label); end
        if isfield(c,'Color') && isnumeric(c.Color) && numel(c.Color)==3
            color=double(c.Color(:)'); if max(color)>1, color=color/255; end
        end
        if isfield(c,'Is4D') && isequal(logical(c.Is4D),true) && isfield(c,'edges') && ~isempty(c.edges)
            edgeOnly=true;
        end
    end
    captions{j}=caption; colors(j,:)=color; useEdge(j)=edgeOnly;
end
assert(~isempty(ids),'No stored structure masks or usable edges.');
sel=1:numel(ids);
if choose && numel(ids)>1
    [sel,ok]=listdlg('ListString',captions,'SelectionMode','multiple','PromptString','Select structures for the active frame');
    if ~ok, return; end
end
for j=sel(:)'
    k=ids(j); m=[];
    if ~useEdge(j)
        bank=ceil(k/64); bit=mod(k-1,64)+1;
        m=bitand(uint64(bits(:,:,:,bank)),bitshift(uint64(1),bit-1))~=0;
    end
    if ~any(m(:)) && k<=numel(ctr)
        m=polygons(ctr(k),native,frame);
    end
    assert(any(m(:)),'Structure %d has no usable mask on this frame.',k);
    m=permute(m,d.order);
    for a=find(d.rev), m=flip(m,a); end
    out.masks{end+1}=m; out.names{end+1}=captions{j}; out.colors(end+1,:)=colors(j,:);
end
layer=out;
end

function m=polygons(c,sz,frame)
assert(isfield(c,'edges') && ~isempty(c.edges),'Missing contour edges.');
assert(~isfield(c,'IsVessel')||isempty(c.IsVessel)||~c.IsVessel,'Vessel centerlines are not closed regions.');
dynamic=isfield(c,'Is4D')&&~isempty(c.Is4D)&&logical(c.Is4D);
m=false(sz); currentView=[];
for e=reshape(c.edges,1,[])
    if dynamic
        assert(isfield(e,'image_num') && isscalar(e.image_num),'Missing contour frame.');
        if e.image_num~=frame, continue; end
    end
    axisID=e.viewdir; z=e.sliceno;
    assert(isscalar(axisID)&&ismember(axisID,1:3)&&isscalar(z)&&z==fix(z)&&z>=1&&z<=sz(axisID),'Invalid contour plane.');
    assert(isempty(currentView)||currentView==axisID,'Mixed-plane curves need a raster mask.');
    currentView=axisID; order=[2 3 1;1 3 2;1 2 3]; axesID=order(axisID,:);
    idx={':',':',':'}; idx{axisID}=z;
    plane=permute(m(idx{:}),axesID);
    xs=e.x; ys=e.y;
    if ~iscell(xs), xs={xs}; ys={ys}; end
    assert(numel(xs)==numel(ys),'Contour segment count mismatch.');
    for r=1:numel(xs)
        x=double(xs{r}(:)); y=double(ys{r}(:));
        assert(numel(x)==numel(y)&&numel(x)>=3&&all(isfinite([x;y])),'Invalid polygon.');
        assert(min(x)>=.5 && min(y)>=.5 && max(x)<=size(plane,2)+.5 && max(y)<=size(plane,1)+.5,'Contour outside grid.');
        assert(norm([x(1)-x(end) y(1)-y(end)])<=1,'Open curve requires a verified mask.');
        ix=max(1,floor(min(x))):min(size(plane,2),ceil(max(x)));
        iy=max(1,floor(min(y))):min(size(plane,1),ceil(max(y)));
        [xx,yy]=meshgrid(ix,iy);
        plane(iy,ix)=xor(plane(iy,ix),inpolygon(xx,yy,x,y));
    end
    m(idx{:})=ipermute(plane,axesID);
end
end
