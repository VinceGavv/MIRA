function clRunPlugin(d,c,demo)
folder=fullfile(fileparts(mfilename('fullpath')),'Plugins');
if demo
    d=clDemo(); c=clDemoContext(d); fn='CLP_Identity';
else
    files=dir(fullfile(folder,'CLP_*.m'));
    names={files.name};
    [id,ok]=listdlg('ListString',names,'SelectionMode','single','ListSize',[360 240],...
        'PromptString','Run trusted local MATLAB code on this volume');
    if ~ok, return; end
    [~,fn]=fileparts(names{id});
end
old=path; restore=onCleanup(@()path(old)); %#ok<NASGU>
addpath(folder,'-begin'); rehash;
assert(isvarname(fn) && strcmp(which(fn),fullfile(folder,[fn '.m'])),'Plugin name conflicts with MATLAB path.');
handler=str2func(fn); A=clValues(d.V,c.huMap);
if nargin(handler)==1
    B=handler(A);
else
    B=handler(A,c);
end
assert(isnumeric(B)&&isreal(B)&&isequal(size(A),size(B)),'Plugin must return a real volume on the same grid.');
B=single(B); assert(all(isfinite(B(:))),'Nonfinite plugin output.');
clCompare(A,B,c,'images',fn);
end
