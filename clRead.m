function d=clRead(path)
% A maps zero-based source array indices to RAS millimetres.
d=struct('header',uint8([]),'endian','ieee-le','unit','intensity');
if isfolder(path)
    [v,A,d.dicomScale]=readSeries(path);
    d.unit='HU';
else
    src=path;
    if endsWith(path,'.gz','IgnoreCase',true)
        folder=tempname; mkdir(folder);
        clean=onCleanup(@()rmdir(folder,'s')); %#ok<NASGU>
        files=gunzip(path,folder); src=files{1};
    end
    info=niftiinfo(src);
    assert(ismember(numel(info.ImageSize),[3 4]) && all(info.ImageSize(1:3)>1),'Expected a 3D or 4D scalar image.');
    assert(strcmpi(info.SpaceUnits,'Millimeter'),'Only NIfTI with millimetre units is supported.');
    fid=fopen(src,'r'); assert(fid>=0,'Cannot open image.');
    d.header=fread(fid,348,'*uint8'); fclose(fid);
    assert(isequal(char(d.header(345:347).'),'n+1'),'Single-file NIfTI-1 required.');
    if d.header(1)==0, d.endian='ieee-be'; end
    h=info.raw;
    if h.sform_code>0
        A=double([h.srow_x(:)';h.srow_y(:)';h.srow_z(:)';0 0 0 1]);
    elseif h.qform_code>0
        A=double(info.Transform.T');
    else
        error('Missing spatial transform. Check source orientation.');
    end
    v=niftiread(info);
    assert(isreal(v) && ismember(ndims(v),[3 4]),'Expected a scalar image.');
    v=single(v);
    if info.MultiplicativeScaling~=0
        v=v.*single(info.MultiplicativeScaling)+single(info.AdditiveOffset);
    end
end
[~,base,ext]=fileparts(path); d.name=[base ext];
d.A=A;
[d.V,d.sp,d.order,d.rev]=clOrient(v,A);
d=clSeries(d);
end

function [v,A,scale]=readSeries(folder)
files=dir(folder); files=files(~[files.isdir]);
list={}; paths={}; ids={};
for k=1:numel(files)
    path=fullfile(folder,files(k).name);
    try
        h=dicominfo(path);
    catch
        continue
    end
    if isfield(h,'Modality') && strcmpi(h.Modality,'CT') && isfield(h,'Rows')
        list{end+1}=h; paths{end+1}=path; ids{end+1}=h.SeriesInstanceUID; %#ok<AGROW>
    end
end
assert(~isempty(list),'No readable CT series in this folder.');
u=unique(ids);
if numel(u)>1
    [id,ok]=listdlg('ListString',u,'SelectionMode','single','ListSize',[490 230],...
        'PromptString','Choose CT SeriesInstanceUID');
    if ~ok, error('No series selected.'); end
    keep=strcmp(ids,u{id}); list=list(keep); paths=paths(keep);
end
n=numel(list); assert(n>1,'Need multiple single-frame CT files.');
h=list{1}; o=double(h.ImageOrientationPatient(:)); s=double(h.PixelSpacing(:));
normal=cross(o(1:3),o(4:6)); positions=zeros(3,n);
for k=1:n
    g=list{k};
    assert(g.Rows==h.Rows && g.Columns==h.Columns && ...
        norm(double(g.ImageOrientationPatient(:))-o)<1e-5 && ...
        norm(double(g.PixelSpacing(:))-s)<1e-5 && ...
        strcmp(g.FrameOfReferenceUID,h.FrameOfReferenceUID),'Inconsistent CT geometry.');
    positions(:,k)=double(g.ImagePositionPatient(:));
end
[z,index]=sort(normal'*positions); dz=median(diff(z));
origin=positions(:,index(1));
assert(dz>0 && all(diff(z)>0) && max(abs(positions(:,index)-...
    (origin+normal*(0:n-1)*dz)),[],'all')<.05,'Duplicate, missing, tilted or uneven slices.');
A=diag([-1 -1 1 1])*[o(4:6)*s(1) o(1:3)*s(2) normal*dz origin;0 0 0 1];
v=zeros(double(h.Rows),double(h.Columns),n,'single');
scale=zeros(n,2);
for k=1:n
    g=list{index(k)}; a=dicomread(paths{index(k)});
    assert(ismatrix(a) && isfield(g,'RescaleSlope') && isfield(g,'RescaleIntercept'),...
        'Expected a single frame with linear rescaling.');
    if isfield(g,'RescaleType'), assert(strcmpi(strtrim(g.RescaleType),'HU'),'Non-HU CT.'); end
    scale(k,:)=[double(g.RescaleSlope) double(g.RescaleIntercept)];
    assert(scale(k,1)~=0,'Invalid CT slope.');
    v(:,:,k)=single(a)*single(g.RescaleSlope)+single(g.RescaleIntercept);
end
end
