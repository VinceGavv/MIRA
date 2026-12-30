function pr=clMat(file,selection)
% Empty return on cancellation. Optional selection is used for regression tests.
pr=[];
interactive=nargin<2;
info=whos('-file',file);
types={'double','single','uint8','uint16','uint32','uint64','int8','int16','int32','int64','logical'};
labels={}; ids=[];
for k=1:numel(info)
    h=info(k);
    if any(strcmp(h.class,{'struct','cell'})) || ...
            (any(strcmp(h.class,types)) && numel(h.size)>=3 && numel(h.size)<=4)
        ids(end+1)=k; %#ok<AGROW>
        labels{end+1}=describe(h.name,h.class,h.size); %#ok<AGROW>
    end
end
assert(~isempty(ids),'No 3D/4D volume, struct or cell array found. Check variables with whos -file.');
if interactive
    if numel(ids)==1
        idx=1;
    else
        idx=choose(labels,'Choose image variable or saved project');
        if isempty(idx), return; end
    end
    name=info(ids(idx)).name;
else
    name=selection.name;
end
raw=load(file,name);
v=raw.(name); clear raw
if strcmp(name,'project') && isstruct(v) && isscalar(v) && ...
        all(isfield(v,{'data','masks','names','colors','version'}))
    assert(ismember(v.version,[1 2]) && isfield(v.data,'V') && iscell(v.masks) && ...
        ~isempty(v.masks) && numel(v.names)==numel(v.masks) && ...
        isequal(size(v.colors),[numel(v.names) 3]) && ...
        all(cellfun(@(x)islogical(x)&&isequal(size(x),size(v.data.V)),v.masks)),'Invalid project.');
    if v.version==2
        assert(isfield(v.data,'cine') && ndims(v.data.cine)==4 && isfield(v.data,'annotations'),'Missing cine data.');
        n=size(v.data.cine,4); idx=v.data.currentFrame;
        assert(isscalar(idx)&&idx>=1&&idx<=n&&idx==round(idx)&&numel(v.data.annotations)==n,'Invalid frame index.');
        v.data.V=single(v.data.cine(:,:,:,idx));
        for k=1:n
            state=v.data.annotations{k}; if isempty(state), continue; end
            assert(iscell(state.masks) && numel(state.names)==numel(state.masks) && ...
                all(cellfun(@(a)islogical(a)&&isequal(size(a),size(v.data.V)),state.masks)),...
                'Invalid annotation dimensions.');
        end
    end
    pr=v; return
end
pair=[];
while isstruct(v) || iscell(v)
    assert(~isempty(v),'Empty container.');
    if isstruct(v) && isscalar(v)
        if all(isfield(v,{'image4d','mask_from_contours'})) && ndims(v.image4d)==4 && ~isempty(v.mask_from_contours)
            if interactive
                answer=questdlg('Found image4d and mask_from_contours. Load them together?',...
                    'Paired MAT import','Image + contours','Choose field','Cancel','Image + contours');
                if isempty(answer) || strcmp(answer,'Cancel'), return; end
                joint=strcmp(answer,'Image + contours');
            else
                joint=isfield(selection,'pair');
            end
            if joint
                if interactive, pair=clPaired(v); else, pair=clPaired(v,selection.pair); end
                if isempty(pair), return; end
                v=v.image4d; name=[name '.image4d']; break
            end
        end
        fields=fieldnames(v); labels=cell(size(fields));
        for k=1:numel(fields)
            x=v.(fields{k}); labels{k}=describe(fields{k},class(x),size(x));
        end
        assert(~isempty(labels),'No fields in this struct.');
        idx=choose(labels,['Choose image field in ' name]);
        if isempty(idx), return; end
        v=v.(fields{idx}); name=[name '.' fields{idx}]; %#ok<AGROW>
    else
        idx=askIndex(numel(v),'Container element');
        if isempty(idx), return; end
        if iscell(v), v=v{idx}; else, v=v(idx); end
        name=sprintf('%s(%d)',name,idx);
    end
end
assert((isnumeric(v)||islogical(v)) && isreal(v) && ndims(v)>=3 && ndims(v)<=4,...
    'Select a real 3D volume or 4D volume with time in dimension 4.');
if isempty(pair) && ~interactive && isfield(selection,'frame')
    v=v(:,:,:,selection.frame);
end
sz=[size(v,1) size(v,2) size(v,3)];
assert(all(sz>1),'Each spatial dimension must have at least two voxels.');
if interactive
    opts=inputdlg({sprintf('%s  [%d x %d x %d]  %d frame(s) | Display order',name,sz,size(v,4)),...
        'Spacing in ORIGINAL dimension order (mm). Blank = voxel units',...
        'Flip displayed dimensions (1 = flip, 0 = keep)',...
        'Intensity label (e.g. HU if verified)'},'MAT image settings',1,{'1 2 3','','0 0 0','intensity'});
    if isempty(opts), return; end
else
    opts=selection.opts;
end
order=triple(opts{1}); rev=triple(opts{3});
assert(isequal(sort(order),1:3) && all(ismember(rev,[0 1])),'Use a permutation of 1 2 3 and three flip flags.');
known=~isempty(strtrim(opts{2})); sp=[1 1 1];
if known, sp=triple(opts{2}); assert(all(sp>0),'Spacing must be positive.'); end
v=permute(v,[order 4]);
for k=find(rev), v=flip(v,k); end
assert(all(isfinite(v(:))),'Nonfinite voxel values. Check the selected variable.');
[~,base]=fileparts(file);
d=struct('V',v,'name',[base ' / ' name],'sp',sp(order),'order',order,'rev',logical(rev),...
    'unit',opts{4},'A',[],'header',uint8([]),'endian','ieee-le','spacingKnown',known);
d=clSeries(d);
pr=struct('version',1,'data',d,'names',{{}},'masks',{{}},'colors',[]);
if ~isempty(pair), pr=clAttach(pr,pair); end
end

function s=describe(name,type,sz)
dims=sprintf('%d x ',sz); s=sprintf('%s    [%s]    %s',name,dims(1:end-3),type);
end

function idx=choose(labels,prompt)
[idx,ok]=listdlg('ListString',labels,'SelectionMode','single','ListSize',[480 240],'PromptString',prompt);
if ~ok, idx=[]; end
end

function idx=askIndex(n,prompt)
a=inputdlg(sprintf('%s (1 to %d)',prompt,n),'MAT',1,{'1'});
if isempty(a), idx=[]; return; end
idx=str2double(a{1}); assert(idx>=1 && idx<=n && idx==fix(idx),'Invalid index.');
end

function t=triple(s)
t=str2double(regexp(strtrim(s),'[,;\s]+','split'));
assert(numel(t)==3 && all(isfinite(t)) && isreal(t),'Enter three numbers separated by spaces.');
end
