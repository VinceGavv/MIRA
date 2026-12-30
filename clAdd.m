function result=clAdd(d,frame,nframes,pointsOnly)
% Stage an annotation-only import. Never return an image or change the base.
result=[]; filter='*.mat;*.nii;*.nii.gz';
if pointsOnly, filter='*.mat'; end
[file,folder]=uigetfile(filter,'Add to current image'); if isequal(file,0), return; end
path=fullfile(folder,file);
ms={}; labels={}; points=struct('name',{},'xyz',{}); grid=false; m=[]; sourceFrame=[];
if endsWith(file,'.mat','IgnoreCase',true)
    meta=whos('-file',path); vars={meta.name};
    isLegacy=ismember('handles',vars) || (pointsOnly && ismember('landmark_data',vars)) || ...
        (~pointsOnly && any(ismember({'contours','contour_masks','mask_from_contours','contour'},vars)));
    if isLegacy && ~ismember('project',vars)
        if ismember('handles',vars)
            r=load(path,'handles'); h=r.handles;
        else
            keys=intersect(vars,{'contours','contour_masks','mask_from_contours','contour','landmark_data'});
            h=load(path,keys{:});
        end
        candidate=clStructureLayer(h,d,frame,nframes,pointsOnly);
        if isempty(candidate), return; end
        prompt=sprintf('Append %d structures and %d points to frame %d? Verify same CT, orientation, spacing and phase. No image is added.',...
            numel(candidate.masks),numel(candidate.points),frame);
        if strcmp(questdlg(prompt,'Confirm alignment','Add','Cancel','Cancel'),'Add'), result=candidate; end
        return
    elseif ismember('project',vars)
        r=load(path,'project'); pr=r.project;
        assert(isfield(pr,'data') && isfield(pr,'masks'),'Unrecognized project.');
        src=pr.data; grid=clGridCheck(d,src,size(src.V));
        entry=pr;
        if isfield(src,'cine')
            assert(size(src.cine,4)==nframes,'Frame counts differ.');
            sourceFrame=frame;
            if frame~=src.currentFrame
                entry=src.annotations{frame};
                assert(~isempty(entry),'No annotations on this frame.');
            end
        end
        if pointsOnly
            if isfield(entry,'points'), points=entry.points;
            elseif isfield(src,'points'), points=src.points; end
        else
            ms=entry.masks; labels=entry.names;
        end
    elseif all(ismember({'masks','names','affineRAS','spacingMM'},vars))
        keys=intersect(vars,{'masks','names','affineRAS','spacingMM','frame','frameCount','landmarks'});
        r=load(path,keys{:});
        if isfield(r,'frame'), sourceFrame=r.frame; end
        if isfield(r,'frameCount') && r.frameCount>1, assert(r.frameCount==nframes,'Frame counts differ.'); end
        assert(~isempty(r.masks),'Missing spatial grid.');
        src.A=r.affineRAS; rawSize=size(r.masks{1});
        if isempty(src.A)
            src.order=d.order; src.rev=d.rev; src.spacingKnown=~isempty(r.spacingMM);
            if src.spacingKnown, src.sp=r.spacingMM(src.order); end
        else
            [~,src.sp,src.order,src.rev]=clOrient(r.masks{1},src.A);
        end
        sz=rawSize(src.order); grid=clGridCheck(d,src,sz);
        if pointsOnly
            assert(isfield(r,'landmarks'),'No exported landmarks.');
            for k=1:numel(r.landmarks)
                a=r.landmarks(k); q=double(a.indexIJK(:)'); q=q(src.order);
                q(src.rev)=sz(src.rev)+1-q(src.rev);
                points(k)=struct('name',a.name,'xyz',q([2 1 3]));
            end
        else
            labels=r.names;
            for k=1:numel(r.masks), ms{k}=toDisplay(r.masks{k},src); end
        end
    else
        assert(~pointsOnly,'Select a MIRA project or ROI MAT with landmarks.');
        candidates={};
        for k=1:numel(meta)
            x=meta(k);
            if ismember(numel(x.size),[3 4]) && isempty(regexpi(x.name,'^(image|img|ct|cbct|volume|scan)(4d|3d|[0-9]*)$','once')) && ...
                    (strcmp(x.class,'logical') || ~isempty(regexpi(x.name,'mask|label|roi|seg|contour','once')))
                candidates{end+1}=x.name; %#ok<AGROW>
            end
        end
        assert(~isempty(candidates),'No mask field. For CT use Open. Save a verified standalone label map as mask.');
        [k,ok]=listdlg('ListString',candidates,'SelectionMode','single','PromptString','Select a verified mask field');
        if ~ok, return; end
        field=candidates{k};
        r=load(path,field); m=r.(field);
        clear r
        if ndims(m)==4
            assert(size(m,4)==nframes,'Frame counts differ.'); m=m(:,:,:,frame); sourceFrame=frame;
        end
        assert(ndims(m)==3,'Expected a nonempty volumetric mask.');
        m=toDisplay(m,d);
        assert(isequal(size(m),size(d.V)),'Different grid size.');
    end
else
    src=clRead(path);
    if isfield(src,'cine')
        assert(size(src.cine,4)==nframes,'Frame counts differ.');
        m=src.cine(:,:,:,frame); sourceFrame=frame;
    else
        m=src.V;
    end
    grid=clGridCheck(d,src,size(m));
end
if ~isempty(sourceFrame), assert(isequal(sourceFrame,frame),'Frame mismatch. Switch to the source frame first.'); end
if ~isempty(m)
    codes=clLabelCodes(m);
    if numel(codes)==1
        ms={m~=0}; labels={file};
    else
        mode=questdlg(sprintf('%d discrete codes. Confirm encoding. CT images must use Open.',numel(codes)),...
            'Mask encoding','Label IDs','Bit flags','Cancel','Cancel');
        if strcmp(mode,'Label IDs')
            ids=codes; choices=cellstr("Label "+string(ids));
        elseif strcmp(mode,'Bit flags')
            ids=find(arrayfun(@(i)any(bitget(codes,i)),1:64)); choices=cellstr("Bit "+string(ids(:)));
        else
            return
        end
        [sel,ok]=listdlg('ListString',choices,'SelectionMode','multiple','PromptString','Select labels to add');
        if ~ok, return; end
        for i=sel(:)'
            if strcmp(mode,'Label IDs'), ms{end+1}=m==cast(ids(i),'like',m);
            else, ms{end+1}=bitget(uint64(m),ids(i))~=0; end %#ok<AGROW>
            labels{end+1}=choices{i}; %#ok<AGROW>
        end
    end
end
if pointsOnly
    assert(~isempty(points),'No points on this frame.');
    bounds=size(d.V); bounds=bounds([2 1 3]);
    for k=1:numel(points)
        q=points(k).xyz;
        assert(isequal(size(q),[1 3]) && all(q>=1 & q<=bounds & q==fix(q)),'Point outside image.');
    end
    msg=sprintf('%d landmarks',numel(points));
else
    assert(iscell(ms) && numel(ms)==numel(labels) && all(cellfun(@(a)islogical(a)&&isequal(size(a),size(d.V)),ms)),...
        'Invalid mask or dimensions.');
    ids=find(cellfun(@(a)any(a(:)),ms));
    assert(~isempty(ids),'No contours on this frame.');
    if numel(ids)>1 && isempty(m)
        [sel,ok]=listdlg('ListString',labels(ids),'SelectionMode','multiple','PromptString','Choose structures to add');
        if ~ok, return; end
        ids=ids(sel);
    end
    ms=ms(ids); labels=labels(ids); msg=sprintf('%d ROI(s)',numel(ids));
end
check='Grid matched. Confirm same study and phase.';
if ~grid, check='No verified affine. Confirm same study, orientation, origin, spacing and phase.'; end
if ~strcmp(questdlg(sprintf('Add %s to frame %d?\n%s\n%s',msg,frame,file,check),...
        'Append annotations','Add','Cancel','Cancel'),'Add'), return; end
result=struct(); result.masks=ms; result.names=labels; result.points=points;
end

function m=toDisplay(m,d)
m=permute(m,d.order);
for j=find(d.rev), m=flip(m,j); end
end
