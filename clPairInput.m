function [v,caption]=clPairInput(d,kind)
v=[]; caption=''; assert(~strcmp(kind,'mask'),'Use the dedicated annotation reader.');
if strcmp(kind,'Compare DICOM')
    path=uigetdir(pwd,'Second CT series'); if isequal(path,0), return; end
else
    [file,folder]=uigetfile('*.mat;*.nii;*.nii.gz','Same grid only');
    if isequal(file,0), return; end
    path=fullfile(folder,file);
end
if endsWith(path,'.mat','IgnoreCase',true)
    pr=clMat(path); if isempty(pr), return; end
    other=pr.data;
else
    other=clRead(path);
end
if isfield(other,'cine')
    n=size(other.cine,4);
    answ=inputdlg(sprintf('Comparison frame (1 to %d)',n),'Compare',1,{num2str(other.currentFrame)});
    if isempty(answ), return; end
    id=str2double(answ{1});
    assert(isscalar(id) && isreal(id) && id>=1 && id<=n && id==round(id),'Invalid comparison frame.');
    other.V=single(other.cine(:,:,:,id));
end
if ~clGridCheck(d,other,size(other.V))
    if ~strcmp(questdlg('Missing affine. Have you verified matched orientation, spacing and origin?',...
            'Unverified grid','Verified','Cancel','Cancel'),'Verified'), return; end
end
caption=other.name;
    if ~isfield(other,'huMap')
        other.huMap=[];
        if any(strcmpi(other.unit,{'HU','sim HU'})), other.huMap=[1 0]; end
    end
    assert(isempty(d.huMap)==isempty(other.huMap),'Intensity units differ. Match calibration first.');
    if isempty(d.huMap) && ~strcmp(questdlg('Are both images in the same intensity units?',...
            'Check units','Yes','Cancel','Cancel'),'Yes'), return; end
    v=clValues(other.V,other.huMap);
end
