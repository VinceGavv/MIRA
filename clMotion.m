function clMotion(cmd,d,c)
demo=strcmp(cmd,'Motion demo'); vector=strcmp(cmd,'DVF arrows');
if demo
    d=clDemo(); c=clDemoContext(d); n=16;
    [sel,ok]=listdlg('ListString',{'Cine','Displacement arrows'},'SelectionMode','single','PromptString','Synthetic rigid translation');
    if ~ok, return; end
    vector=sel==2;
else
    [file,folder]=uigetfile('*.mat','4D variable in current display order'); if isequal(file,0), return; end
    path=fullfile(folder,file); info=whos('-file',path);
    candidates=info(arrayfun(@(a)numel(a.size)==4 && isequal(a.size(1:3),size(d.V)),info));
    assert(~isempty(candidates),'Expected [row column slice time] or [row column slice 3] on the current display grid.');
    msg='Select time series in same grid and stored intensity scale as active image';
    if vector, msg='Select display-grid DVF: components [column row slice] in voxels'; end
    [sel,ok]=listdlg('ListString',{candidates.name},'SelectionMode','single','PromptString',msg,'ListSize',[480 250]);
    if ~ok, return; end
    name=candidates(sel).name; r=load(path,name); data=r.(name); clear r
    assert(isnumeric(data)&&isreal(data)&&all(isfinite(data(:))),'Expected finite numeric frames.');
    n=size(data,4); if vector, assert(n==3,'Expected three displacement components.'); end
end
order=[2 1 3;1 3 2;2 3 1]; o=order(c.plane,:); step=c.spacing(o);
count=size(d.V,o(3)); z=c.index; frame=1; playing=false;
f=figure('Name',cmd,'NumberTitle','off','MenuBar','none','Color',[.06 .08 .11]);
a=axes('Parent',f,'Position',[.05 .21 .9 .71]);
slice=uicontrol(f,'Style','slider','Units','normalized','Position',[.05 .11 .9 .05],...
    'Min',1,'Max',count,'Value',z,'SliderStep',[1 min(10,count-1)]/(count-1),'Callback',@slide);
if ~vector
    phase=uicontrol(f,'Style','slider','Units','normalized','Position',[.05 .03 .65 .05],...
        'Min',1,'Max',n,'Value',1,'SliderStep',[1 1]/(n-1),'Callback',@seek);
    play=uicontrol(f,'Style','pushbutton','String','Play','Units','normalized','Position',[.74 .02 .21 .07],'Callback',@toggle);
end
f.WindowKeyPressFcn=@navigation;
render();
    function navigation(~,ev)
        if ~any(strcmp(ev.Key,{'leftarrow','rightarrow','uparrow','downarrow'})), return; end
        if ~vector, playing=false; play.String='Play'; end
        if any(strcmp(ev.Key,{'leftarrow','rightarrow'}))
            z=min(count,max(1,z+2*strcmp(ev.Key,'rightarrow')-1)); slice.Value=z;
        elseif ~vector
            frame=mod(frame-1+2*strcmp(ev.Key,'uparrow')-1,n)+1; phase.Value=frame;
        end
        render();
    end
    function slide(~,~)
        z=round(slice.Value); render();
    end
    function seek(~,~)
        frame=round(phase.Value); render();
    end
    function toggle(~,~)
        playing=~playing;
        if ~playing, play.String='Play'; return; end
        play.String='Pause';
        while isgraphics(f) && playing
            frame=mod(frame,n)+1; phase.Value=frame; render(); pause(.12);
        end
    end
    function plane=extract(component)
        subs={':',':',':',component}; subs{o(3)}=z;
        plane=permute(data(subs{:}),[o(2) o(1) o(3) 4]);
    end
    function render()
        if demo || vector
            img=clPlane(d.V,c.plane,z);
            if ~vector, img=circshift(img,[0 round(7*sin(2*pi*(frame-1)/n))]); end
        else
            img=extract(frame);
        end
        cla(a); imagesc(a,clValues(img,c.huMap),c.limits); colormap(a,gray(256)); axis(a,'image'); axis(a,'off');
        daspect(a,[1./step(1:2) 1]); if c.plane~=1, a.YDir='normal'; end
        txt=sprintf('Slice %d / %d',z,count);
        if vector
            if demo
                u=7*ones(size(img)); v=zeros(size(img));
            else
                components=[2 1 3]; u=extract(components(o(1))); v=extract(components(o(2)));
            end
            stride=max(1,ceil(max(size(img))/24)); ix=1:stride:size(img,2); iy=1:stride:size(img,1);
            hold(a,'on'); quiver(a,ix,iy,double(u(iy,ix)),double(v(iy,ix)),0,'Color',[1 .78 .2]); hold(a,'off');
            txt=[txt '   |   In-plane vectors (vox)'];
        else
            txt=sprintf('%s   |   Frame %d / %d',txt,frame,n);
        end
        title(a,txt,'Color','w');
    end
end
