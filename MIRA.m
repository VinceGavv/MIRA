function MIRA(volume)
% MIRA - Medical Imaging and Research Assistant
% MIRA or MIRA(V), V in [row column slice (frame)] order.
loaded=nargin>0 && isstruct(volume) && isfield(volume,'data') && isfield(volume,'masks');
if nargin>0 && ~loaded
    assert((isnumeric(volume)||islogical(volume)) && isreal(volume) && ...
        ismember(ndims(volume),[3 4]) && all(size(volume)>1) && all(isfinite(volume(:))),...
        'Expected finite [row column slice (frame)] data.');
end
% Research contour editor. Run MIRA from this directory.
bg=[.075 .095 .13]; fg=[.88 .92 .97]; accent=[.27 .87 .77];
palette=[accent;1 .58 .25;.48 .70 1;1 .42 .60;.84 .70 1;.87 .92 .37];
f=figure('Name','MIRA','NumberTitle','off','MenuBar','none','ToolBar','none',...
    'WindowStyle','normal','Units','normalized','Position',[.03 .07 .94 .85],'Color',bg,'Visible','off');
ax=gobjects(1,3); im=ax; hx=ax; hy=ax;
pos=[.224 .115 .495 .755;.737 .54 .25 .33;.737 .115 .25 .36];
for i=1:3
    ax(i)=axes('Parent',f,'Units','normalized','Position',pos(i,:),...
        'Color','k','Visible','off','YDir','reverse','NextPlot','add');
    disableDefaultInteractivity(ax(i)); ax(i).Toolbar.Visible='off';
    im(i)=image(ax(i),'CData',zeros(2,2,3),'HitTest','on');
    hx(i)=line(ax(i),nan,nan,'Color',[.4 .73 .85],'HitTest','off');
    hy(i)=line(ax(i),nan,nan,'Color',[.4 .73 .85],'HitTest','off');
end
trail=line(ax(1),nan,nan,'LineWidth',1.4,'HitTest','off');
ring=line(ax(1),nan,nan,'Color','w','HitTest','off');
planeNames={'Axial','Sagittal','Coronal'};
views(1)=control('pushbutton',.224,.88,.16,'Axial',[]);
views(2)=control('pushbutton',.737,.88,.25,'Sagittal',[]);
views(3)=control('pushbutton',.737,.489,.25,'Coronal',[]);
spacingBtn=control('pushbutton',.397,.88,.12,'Spacing',@geometry);
btn(.528,.88,.15,'HU calibration',@calibrate);
planes=[]; map=[]; uv=[]; depth=[]; count=[]; spanXY=[]; planeSP=[];
expanded=true; modeID=1; pts=struct('name',{},'xyz',{}); swept=[];
toggle=control('pushbutton',.012,.95,.09,'<  Tools',@togglePanel);
tabs=gobjects(1,3); tabNames={'Browse','Contour','Landmark'};
for i=1:3
    tabs(i)=control('pushbutton',.11+(i-1)*.095,.95,.09,tabNames{i},@(~,~)pick(i));
end
btn(.41,.95,.065,'Undo',@(~,~)history(false));
btn(.48,.95,.065,'Redo',@(~,~)history(true));
zoomMinus=control('pushbutton',.552,.95,.045,'-',@(~,~)zoomBy(-1));
zoomLabel=control('pushbutton',.601,.95,.081,'100%',@resetView);
zoomPlus=control('pushbutton',.686,.95,.045,'+',@(~,~)zoomBy(1));
set([zoomMinus zoomPlus],'FontSize',14,'FontWeight','bold');
set(zoomMinus,'Tag','ZoomOut','TooltipString','Zoom out');
set(zoomLabel,'Tag','ZoomReset','TooltipString','Reset to 100% and recenter','FontWeight','bold','BackgroundColor',accent);
set(zoomPlus,'Tag','ZoomIn','TooltipString','Zoom in');
btn(.739,.95,.055,'Help',@helpBox);
hint=label(.8,.95,.195,'');
btn(.012,.881,.094,'+ ROI',@(~,~)addLayer(false));
btn(.111,.881,.095,'+ Points',@(~,~)addLayer(true));
btn(.012,.835,.094,'NIfTI',@(~,~)openData(1));
btn(.111,.835,.095,'DICOM',@(~,~)openData(2));
btn(.012,.786,.094,'Open MAT',@(~,~)openData(3));
btn(.111,.786,.095,'Save project',@saveProject);
windowLabel=label(.012,.702,.20,'LOW          HIGH');
preset=control('popupmenu',.012,.668,.194,{'Soft tissue','Lung','Bone','Brain','Full range','Custom'},@windowPreset);
widthBox=control('edit',.012,.617,.094,'400',@windowEdit);
levelBox=control('edit',.111,.617,.095,'40',@windowEdit);
sectionLabel=label(.012,.544,.194,'');
roi=control('popupmenu',.012,.501,.194,{'ROI 1'},@selectROI);
snapshot=findall(f,'Type','uicontrol');
btn(.012,.45,.06,'New',@newROI);
btn(.077,.45,.065,'Rename',@renameROI);
btn(.147,.45,.059,'Color',@colorROI);
tool=control('popupmenu',.012,.389,.194,{'Freehand outline','Round brush','Always add','Always erase'},@(~,~)refresh());
brushText=label(.012,.34,.19,'');
brush=control('slider',.012,.296,.194,'',@(~,~)refresh());
set(brush,'Max',30,'Min',1,'Value',4,'SliderStep',[1 5]/29);
btn(.012,.24,.094,'Copy  - 1',@(~,~)copyLayer(-1));
btn(.111,.24,.095,'Copy  + 1',@(~,~)copyLayer(1));
btn(.012,.19,.094,'Interpolate',@interpolate);
btn(.111,.19,.095,'Clear slice',@clearSlice);
contourItems=added(snapshot);
snapshot=findall(f,'Type','uicontrol');
pointList=control('popupmenu',.012,.501,.194,{'No points'},[]);
btn(.012,.45,.094,'Rename',@(~,~)editPoint(false));
btn(.111,.45,.095,'Delete',@(~,~)editPoint(true));
btn(.012,.393,.194,'Go to selected',@goPoint);
pointItems=added(snapshot);
groups={'Measure','Image analysis','Compare','Segmentation','Motion','Research'};
commands={{'Distance','Angle','Polygon area','Line profile','Landmark distances'},...
 {'ROI histogram','All ROI statistics','Slice statistics','Five ROI phantom','2D noise spectrum','Threshold to ROI'},...
 {'Compare MAT or NIfTI','Compare DICOM','Synthetic pair demo'},...
 {'Import mask','Compare two ROIs','ROI union','ROI intersection','ROI subtraction','Duplicate ROI'},...
 {'4D MAT viewer','DVF arrows','Motion demo'},...
 {'Run local plugin','Plugin folder','Test plugin interface'}};
refToggle=control('checkbox',.012,.738,.194,'Static reference',@(~,~)refresh());
set(refToggle,'Value',1,'ForegroundColor',[1 .82 .18],'BackgroundColor',bg,'Visible','off');
snapshot=findall(f,'Type','uicontrol');
category=control('popupmenu',.012,.435,.194,groups,@groupChange);
actionList=control('popupmenu',.012,.38,.194,commands{1},[]);
runBtn=control('pushbutton',.012,.325,.194,'Open tool',@(~,~)dispatch(actionList.String{actionList.Value}));
runBtn.BackgroundColor=accent;

btn(.012,.206,.194,'Quick start',@(~,~)edit(fullfile(fileparts(which('MIRA')),'GUIDE.md')));
browseItems=added(snapshot);
for gi=1:numel(groups)
    parentMenu=uimenu(f,'Label',groups{gi});
    for ci=1:numel(commands{gi})
        command=commands{gi}{ci};
        uimenu(parentMenu,'Label',command,'Callback',@(~,~)dispatch(command));
    end
end
btn(.012,.122,.094,'3D view',@render3D);
btn(.111,.122,.095,'ROI stats',@statistics);
btn(.012,.065,.094,'Mask .nii',@(~,~)exportMask(true));
btn(.111,.065,.095,'ROI MAT',@(~,~)exportMask(false));
sidebar=findall(f,'Type','uicontrol');
sidebar=sidebar(arrayfun(@(u)u.Position(1)<.21 && u.Position(2)<.94,sidebar));
slider=control('slider',.23,.064,.38,'',@sliceChange);
sliceText=label(.62,.064,.11,'');
label(.733,.058,.053,'Frame');
frameBox=control('edit',.789,.064,.056,'1',@typeFrame);
frameBox.Tag='FrameNumber';
frameTotal=label(.85,.058,.05,'/ 1');
playBtn=control('pushbutton',.901,.064,.086,'Play',@togglePlay);
playBtn.BackgroundColor=accent;
frameID=1; frameCount=1; states={}; blank=[]; playing=false; clockHandle=[];
status=label(.012,.006,.45,'');
readout=label(.469,.006,.529,'');
lengthUnit='mm'; d=[]; masks={}; names={}; colors=[]; active=1; p=[]; dims=[]; W=400; L=40;
undoStack={}; redoStack={}; dirty=false; drag=''; last=[]; points=[]; before=[];
panStart=[]; panOrigin=[]; panClick=false; moved=false;
hasImage=nargin>0;
anchor=[]; zoomFactor=1; center=[]; crossOn=false;
if nargin==0
    initialize(clDemo(),{}, {},[]);
elseif loaded
    initialize(volume.data,volume.masks,volume.names,volume.colors); volume=[];
else
    source=struct('V',volume,'name','Workspace volume','sp',[1 1 1],'order',1:3,...
        'rev',false(1,3),'A',[],'header',uint8([]),'endian','ieee-le','unit','intensity','spacingKnown',false);
    initialize(clSeries(source),{}, {},[]);
    source=[]; volume=[];
end
set(f,'WindowButtonDownFcn',@down,'WindowButtonMotionFcn',@motion,...
    'WindowButtonUpFcn',@up,'WindowScrollWheelFcn',@wheel,...
    'WindowKeyPressFcn',@key,'DeleteFcn',@releaseClock,'CloseRequestFcn',@closeApp,'Visible','on');

    function zoomBy(direction)
        if modeID~=1 || ~isempty(drag), return; end
        levels=[1 1.25 1.5 2 2.5 3 4 5 6 8 10 12 16];
        [~,idx]=min(abs(levels-zoomFactor));
        target=levels(max(1,min(numel(levels),idx+direction)));
        [zoomFactor,center]=clZoom(zoomFactor,center,center,target/zoomFactor,spanXY);
        paint(1); zoomLabel.String=sprintf('%d%%',round(100*zoomFactor));
    end
    function beginPan(q,canClick)
        anchor=q; panStart=get(groot,'PointerLocation'); panOrigin=center;
        panClick=canClick; moved=false; drag='pan';
    end
    function movePan()
        delta=get(groot,'PointerLocation')-panStart;
        if ~moved && norm(delta)<3, return; end
        moved=true; f.Pointer='hand';
        box=getpixelposition(ax(1),true);
        ext=spanXY.*planeSP([2 1])/zoomFactor;
        scale=min(box(3:4)./ext);
        if planes(1)==1, delta(2)=-delta(2); end
        center=panOrigin-delta./(scale*planeSP([2 1]));
        center=max([1 1],min(spanXY,center));
        set(ax(1),'XLim',center(1)+[-.5 .5]*spanXY(1)/zoomFactor,...
                  'YLim',center(2)+[-.5 .5]*spanXY(2)/zoomFactor);
        drawnow limitrate nocallbacks
    end
    function startSeries()
        frameCount=1; frameID=1;
        if isfield(d,'cine')
            frameCount=size(d.cine,4); frameID=d.currentFrame;
        end
        states=cell(1,frameCount);
        if isfield(d,'annotations')
            states=d.annotations; d=rmfield(d,'annotations');
        end
        blank=[]; if frameCount>1, blank=false(dims); end
        if frameCount>1
            set(frameBox,'Enable','on'); playBtn.Enable='on';
        else
            set(frameBox,'Enable','off'); playBtn.Enable='off';
        end
        frameTotal.String=sprintf('/ %d',frameCount);
        showFrame();
    end
    function showFrame()
        frameBox.String=num2str(frameID);
    end
    function entry=recordFrame(withHistory)
        entry=struct();
        entry.masks=masks; entry.names=names; entry.colors=colors;
        entry.points=pts; entry.active=active;
        if withHistory
            entry.undo=undoStack; entry.redo=redoStack;
        end
    end
    function jumpFrame(target)
        if modeID~=1 || ~isempty(drag), showFrame(); return; end
        target=mod(target-1,frameCount)+1;
        if target==frameID, showFrame(); return; end
        states{frameID}=recordFrame(true);
        d.V=single(d.cine(:,:,:,target)); frameID=target; d.currentFrame=target;
        entry=states{target}; states{target}=[];
        undoStack={}; redoStack={};
        if isempty(entry)
            masks={blank}; names={'ROI 1'}; colors=palette(1,:); active=1;
            pts=struct('name',{},'xyz',{});
        else
            masks=entry.masks; names=entry.names; colors=entry.colors;
            active=entry.active; pts=entry.points;
            if isfield(entry,'undo'), undoStack=entry.undo; redoStack=entry.redo; end
        end
        set(roi,'Value',1); set(roi,'String',names,'Value',active);
        syncList(1); showFrame(); refresh();
    end
    function typeFrame(~,~)
        halt(); val=str2double(frameBox.String);
        if isfinite(val) && isreal(val) && val==round(val) && val>=1 && val<=frameCount
            jumpFrame(val);
        else
            showFrame(); beep
        end
        focusImage();
    end
    function focusImage()
        % Return keyboard focus after committing a number.
        if isgraphics(f), figure(f); end
    end
    function tick(~,~)
        if ~playing || ~isgraphics(f) || ~isempty(drag), return; end
        try
            jumpFrame(mod(frameID,frameCount)+1);
        catch err
            halt(); errordlg(err.message,'Playback paused');
        end
    end
    function togglePlay(varargin)
        if playing, halt(); return; end
        if modeID~=1 || frameCount<2 || ~isempty(drag), return; end
        if isempty(clockHandle) || ~isvalid(clockHandle)
            clockHandle=timer('ExecutionMode','fixedSpacing','Period',.125,...
                'StartDelay',.125,'TimerFcn',@tick,'Name','MIRA cine');
        end
        playing=true; playBtn.String='Pause'; start(clockHandle);
    end
    function halt()
        playing=false;
        if ~isempty(clockHandle) && isvalid(clockHandle) && strcmp(clockHandle.Running,'on')
            stop(clockHandle);
        end
        if isgraphics(playBtn), playBtn.String='Play'; end
    end
    function releaseClock(~,~)

        halt();
        if ~isempty(clockHandle) && isvalid(clockHandle), delete(clockHandle); end
    end
    function groupChange(~,~)
        set(actionList,'Value',1,'String',commands{category.Value});
    end
    function dispatch(cmd)
        halt();
        if ~isempty(drag), return; end
        try
            ctx=struct('plane',planes(1),'index',p(depth),'xyz',p,'spacing',d.sp,...
                'unit',lengthUnit,'limits',[L-W/2 L+W/2],'roi',masks{active},...
                'name',names{active},'huMap',d.huMap,'landmarks',pts);
            ctx.frame=frameID; ctx.frameCount=frameCount;
            ctx.valuesUnit='intensity';
            if ~isempty(d.huMap), ctx.valuesUnit='HU'; end
            switch cmd
                case {'Distance','Angle','Polygon area','Line profile','Landmark distances',...
                        'ROI histogram','All ROI statistics','Slice statistics','2D noise spectrum'}
                    clAnalysis(cmd,d,ctx,masks,names);
                case 'Five ROI phantom'
                    clFiveROI(d,ctx);
                case 'Threshold to ROI'
                    answ=inputdlg({['Low (' ctx.valuesUnit ')'],'High','ROI name'},'Inclusive range / entire volume',1,...
                        {num2str(L-W/2),num2str(L+W/2),'Threshold'});
                    if isempty(answ), return; end
                    bounds=str2double(answ(1:2));
                    assert(isreal(bounds)&&all(isfinite(bounds))&&bounds(1)<=bounds(2),'Invalid range.');
                    if ~isempty(d.huMap), bounds=(bounds-d.huMap(2))/d.huMap(1); end
                    appendROI(d.V>=bounds(1) & d.V<=bounds(2),answ{3});
                case 'Duplicate ROI'
                    appendROI(masks{active},[names{active} ' copy']);
                case 'Import mask'
                    addLayer(false);
                case {'Compare two ROIs','ROI union','ROI intersection','ROI subtraction'}
                    ids=setdiff(1:numel(names),active);
                    assert(~isempty(ids),'Create or import a second ROI first.');
                    [ii,ok]=listdlg('ListString',names(ids),'SelectionMode','single',...
                        'PromptString',['A = ' names{active} '. Select B']);
                    if ~ok, return; end
                    other=ids(ii); a=masks{active}; b=masks{other};
                    titleText=[names{active} ' / ' cmd ' / ' names{other}];
                    switch cmd
                        case 'ROI union', appendROI(a|b,titleText);
                        case 'ROI intersection', appendROI(a&b,titleText);
                        case 'ROI subtraction', appendROI(a&~b,titleText);
                        otherwise
                            clShowTable(clMetrics(a,b,d.sp,lengthUnit),titleText);
                            clCompare(single(a),single(b),ctx,'masks',titleText);
                    end
                case {'Compare MAT or NIfTI','Compare DICOM'}
                    [v,titleText]=clPairInput(d,cmd);
                    if isempty(v), return; end
                    clCompare(clValues(d.V,d.huMap),v,ctx,'images',titleText);
                case 'Synthetic pair demo'
                    demo=clDemo(); demoCtx=clDemoContext(demo);
                    clCompare(demo.V,circshift(demo.V,[0 5 0])+12,demoCtx,'images','Synthetic shift + offset');
                case {'4D MAT viewer','DVF arrows','Motion demo'}
                    clMotion(cmd,d,ctx);
                case 'Plugin folder'
                    folder=fullfile(fileparts(mfilename('fullpath')),'Plugins');
                    msgbox(folder,'Plugin folder');
                case {'Run local plugin','Test plugin interface'}
                    clRunPlugin(d,ctx,strcmp(cmd,'Test plugin interface'));
            end
        catch err
            errordlg(err.message,cmd);
        end
    end
    function appendROI(m,caption)
        assert(islogical(m) && isequal(size(m),dims),'Invalid mask.');
        assert(any(m(:)),'Empty result. No ROI added.');
        if isempty(strtrim(caption)), caption='Result'; end
        active=numel(masks)+1; names{active}=caption; masks{active}=m;
        colors(active,:)=palette(mod(active-1,size(palette,1))+1,:);
        set(roi,'String',names,'Value',active); dirty=true; pick(2);
    end
    function choosePlane(id)
        if modeID~=1 || ~isempty(drag), return; end
        configure(id); refresh();
    end
    function configure(id)
        planes=[id setdiff(1:3,id)];
        map=[1 2 3;2 3 1;1 3 2]; map=map(planes,:);
        uv=map(1,1:2); depth=map(1,3);
        boundsXYZ=dims([2 1 3]); spanXY=boundsXYZ(uv); count=boundsXYZ(depth);
        mm=d.sp([2 1 3]); planeSP=mm([fliplr(uv) depth]);
        center=(spanXY+1)/2; zoomFactor=1;
        set(slider,'Value',slider.Min);
        set(slider,'Max',count,'Min',1,'Value',p(depth),'SliderStep',[1 min(10,count-1)]/(count-1));
        for jj=1:3
            whichPlane=planes(jj);
            views(jj).String=planeNames{whichPlane};
            views(jj).UserData=whichPlane;
            views(jj).Callback=@(src,~)choosePlane(src.UserData);
        end
        if isempty(d.A)
            views(1).String=[views(1).String '  (MAT axes)'];
        end
    end
    function a=stack(z)
        a=clPlane(masks{active},planes(1),z);
    end
    function put(z,a,id)
        if nargin<3, id=planes(1); end
        orders=[1 2 3;3 1 2;3 2 1]; order=orders(id,:);
        subs={':',':',':'}; subs{order(3)}=z;
        masks{active}(subs{:})=ipermute(a,order);
    end
    function probe(xyz)
        [raw,hu]=clProbe(d,xyz); value='N/A';
        if isfinite(hu), value=sprintf('%.2f',hu); end
        readout.String=sprintf('X %d   Y %d   Z %d     |    Intensity %.8g     |    HU %s',xyz,raw,value);
    end
    function geometry(varargin)
        halt();
        if ~isempty(d.A)
            msgbox(sprintf('File spacing [row column slice] in mm: %.6g  %.6g  %.6g',d.sp),'Geometry'); return
        end
        def='';
        if strcmp(lengthUnit,'mm'), def=sprintf('%.10g %.10g %.10g',d.sp); end
        answer=inputdlg({'Row, column, slice center spacing (mm) in displayed axial order'},...
            'MAT spacing',1,{def});
        if isempty(answer), return; end
        sp=str2double(regexp(strtrim(answer{1}),'[,;\s]+','split'));
        if numel(sp)~=3 || ~isreal(sp) || any(~isfinite(sp)) || any(sp<=0)
            errordlg('Enter three positive numbers, in mm.'); return
        end
        d.sp=reshape(sp,1,3); lengthUnit='mm'; d.spacingKnown=true; dirty=true;
        configure(planes(1)); refresh();
    end
    function calibrate(varargin)
        halt();
        if isfield(d,'dicomScale') || (~isempty(d.A) && any(strcmpi(d.unit,{'HU','sim HU'})))
            msgbox('Loaded image values are already in HU. No additional offset applied.'); return
        end
        def={'',''};
        if ~isempty(d.huMap), def={num2str(d.huMap(1),15),num2str(d.huMap(2),15)}; end
        answ=inputdlg({'Slope (HU = slope * intensity + offset)','Offset (clear both fields for unknown HU)'},...
            'Verified intensity calibration',1,def);
        if isempty(answ), return; end
        if all(cellfun(@(x)isempty(strtrim(x)),answ))
            d.huMap=[];
        else
            vals=str2double(answ);
            if ~isreal(vals) || any(~isfinite(vals)) || vals(1)<=0
                errordlg('Enter a positive slope and finite offset.'); return
            end
            d.huMap=vals(:)';
        end
        dirty=true; preset.Value=5; windowPreset();
    end
    function items=added(prev)
        items=findall(f,'Type','uicontrol');
        items=items(arrayfun(@(u)~any(u==prev),items));
    end
    function togglePanel(varargin)
        expanded=~expanded;
        if expanded
            toggle.String='<  Tools'; left=.224; span=.495;
        else
            toggle.String='>  Tools'; left=.012; span=.707;
        end
        ax(1).Position=[left .115 span .755];
        views(1).Position=[left .88 .16 .038];
        slider.Position=[left .064 span-.116 .038];
        layout();
    end
    function pick(id)
        halt();
        if ~isempty(drag), return; end
        modeID=id; layout(); refresh();
    end
    function layout()
        set(tabs,'BackgroundColor',[.88 .91 .94]);
        tabs(modeID).BackgroundColor=accent;
        free='off'; if modeID==1, free='on'; end
        set([views(:);slider;zoomMinus;zoomLabel;zoomPlus;spacingBtn],'Enable',free);
        if frameCount>1, set([playBtn frameBox],'Enable',free); end
        set(sidebar,'Visible','off');
        if ~expanded, return; end
        set(sidebar,'Visible','on');
        if ~isfield(d,'referenceMask'), refToggle.Visible='off'; end
        set([contourItems(:);pointItems(:);browseItems(:)],'Visible','off');
        roi.Visible='on'; sectionLabel.String='ACTIVE ROI';
        if modeID==1
            set(browseItems,'Visible','on');
        elseif modeID==2
            set(contourItems,'Visible','on');
        elseif modeID==3
            sectionLabel.String='LANDMARKS'; roi.Visible='off';
            set(pointItems,'Visible','on');
        end
    end
    function changePoints(next,where)
        undoStack{end+1}={0,where,pts,next};
        if numel(undoStack)>40, undoStack(1)=[]; end
        redoStack={}; pts=next; dirty=true; syncList(numel(pts)); refresh();
    end
    function syncList(idx)
        labels={pts.name};
        if isempty(labels), labels={'No points'}; end
        set(pointList,'Value',1,'String',labels);
        pointList.Value=max(1,min(idx,numel(labels)));
    end
    function goPoint(varargin)
        if isempty(pts), return; end
        if modeID~=1, pick(1); end
        p=pts(pointList.Value).xyz; crossOn=true; center=p(uv);
        if zoomFactor==1, center=(spanXY+1)/2; end
        refresh();
    end
    function editPoint(remove)
        halt();
        if isempty(pts), return; end
        idx=pointList.Value; next=pts; where=pts(idx).xyz;
        if remove
            next(idx)=[];
        else
            reply=inputdlg('Point name','Rename',1,{pts(idx).name});
            if isempty(reply) || isempty(strtrim(reply{1})), return; end
            next(idx).name=strtrim(reply{1});
        end
        changePoints(next,where); syncList(idx);
    end
    function drawPoints(j)
        delete(findobj(ax(j),'Tag','Landmark'));
        idx=map(j,:);
        for k=1:numel(pts)
            xy=pts(k).xyz(idx);
            if xy(3)~=p(idx(3)), continue; end
            text(ax(j),xy(1),xy(2),['  ' pts(k).name],'Color',[1 .8 .2],...
                'Interpreter','none','Clipping','on','HitTest','off','PickableParts','none','Tag','Landmark');
            line(ax(j),xy(1),xy(2),'Marker','+','MarkerSize',12,'LineWidth',2,...
                'Color',[1 .8 .2],'HitTest','off','PickableParts','none','Tag','Landmark');
        end
    end
    function c=control(style,x,y,w,str,cb)
        c=uicontrol(f,'Style',style,'Units','normalized','Position',[x y w .038],...
            'String',str,'FontSize',10,'Callback',cb,'BackgroundColor',[.16 .20 .26],...
            'ForegroundColor',fg);
        if any(strcmp(style,{'popupmenu','edit','pushbutton'}))
            set(c,'BackgroundColor',[.88 .91 .94],'ForegroundColor',[.07 .11 .16]);
        end
    end
    function btn(x,y,w,str,cb)
        control('pushbutton',x,y,w,str,cb);
    end
    function c=label(x,y,w,str)
        c=control('text',x,y,w,str,[]);
        set(c,'BackgroundColor',bg,'ForegroundColor',accent,'HorizontalAlignment','left','FontWeight','bold');
    end
    function initialize(data,m,n,c)
        halt(); d=data; dims=size(d.V); p=ceil(dims([2 1 3])/2);
        lengthUnit='mm';
        if isfield(d,'spacingKnown') && ~d.spacingKnown, lengthUnit='vox'; end
        if ~isfield(d,'huMap')
            d.huMap=[];
            if any(strcmpi(strtrim(d.unit),{'HU','sim HU'})), d.huMap=[1 0]; end
        end
        if isempty(m)
            m={false(dims)}; n={'ROI 1'}; c=palette(1,:);
        end
        masks=m; names=n; colors=c; active=1; dirty=false;
        undoStack={}; redoStack={}; drag=''; tool.Value=2; modeID=1; crossOn=false;
        pts=struct('name',{},'xyz',{});
        if isfield(d,'points'), pts=d.points; d=rmfield(d,'points'); end
        if isfield(d,'startXYZ')
            p=d.startXYZ; d=rmfield(d,'startXYZ');
        end
        refToggle.Value=1;
        startSeries(); syncList(1); layout();
        set(roi,'String',names,'Value',1);
        configure(1); preset.Value=1;
        if isempty(d.huMap) || isempty(d.A), preset.Value=5; end
        windowPreset();
    end
    function refresh()
        for j=1:3, paint(j); end
        z=p(depth); slider.Value=z; zoomLabel.String=sprintf('%d%%',round(100*zoomFactor));
        letters='XYZ'; sliceText.String=sprintf('%c   %d / %d',letters(depth),z,count);
        brushText.String=sprintf('RADIUS    %d %s',round(brush.Value),lengthUnit);
        mode=tabNames{modeID};
        hint.String='Drag to pan  /  Scroll slices';
        if modeID==2
            mode=tool.String{tool.Value};
            hint.String=sprintf('R %d %s  /  Esc to exit',round(brush.Value),lengthUnit);
            if tool.Value==1, hint.String='Locked   /   Esc to exit'; end
        elseif modeID==3
            hint.String='Click to mark  /  Esc';
        end
        status.String=sprintf('%s  |  %s  |  %.4g x %.4g x %.4g %s',names{active},mode,d.sp,lengthUnit);
        probe(p);
        flag=''; if dirty, flag=' *'; end
        if isfield(d,'referenceMask') && refToggle.Value, flag=[flag '   |   STATIC REFERENCE']; end
        f.Name=sprintf('MIRA 0.12   /   %s   /   Frame %d of %d%s',d.name,frameID,frameCount,flag);
        set(ring,'Color','w','XData',nan,'YData',nan);
    end
    function a=section(v,j)
        a=clPlane(v,planes(j),p(map(j,3)));
    end
    function paint(j)
        a=section(d.V,j);
        if ~isempty(d.huMap), a=single(a).*d.huMap(1)+d.huMap(2); end
        gray=max(0,min(1,(single(a)-L)/W+.5));
        rgb=repmat(gray,1,1,3);
        for k=[setdiff(1:numel(masks),active) active]
            m=section(masks{k},j);
            if ~any(m(:)), continue; end
            edge=m & conv2(single(m),[0 1 0;1 1 1;0 1 0],'same')<5;
            alpha=single(m)*(.08+.32*(k==active)); alpha(edge)=1;
            for channel=1:3
                rgb(:,:,channel)=rgb(:,:,channel).*(1-alpha)+alpha*colors(k,channel);
            end
        end
        if isfield(d,'referenceMask') && refToggle.Value
            ref=section(d.referenceMask,j);
            edge=ref & conv2(single(ref),[0 1 0;1 1 1;0 1 0],'same')<5;
            gold=[1 .82 .12];
            for ch=1:3
                layer=rgb(:,:,ch); layer(edge)=gold(ch); rgb(:,:,ch)=layer;
            end
        end
        [ny,nx]=size(a);
        set(im(j),'CData',rgb,'XData',[1 nx],'YData',[1 ny]);
        indices=map(:,1:2); q=p(indices(j,:)); sp=d.sp([2 1 3]);
        step=sp(indices(j,:));
        set(ax(j),'DataAspectRatio',[1./step 1],'XLim',[.5 nx+.5],'YLim',[.5 ny+.5],'YDir','normal');
        if planes(j)==1, ax(j).YDir='reverse'; end
        if j==1
            set(ax(j),'XLim',center(1)+[-.5 .5]*nx/zoomFactor,...
                'YLim',center(2)+[-.5 .5]*ny/zoomFactor);
        end
        set(hx(j),'XData',[.5 nx+.5],'YData',[1 1]*q(2),'Visible','on');
        set(hy(j),'YData',[.5 ny+.5],'XData',[1 1]*q(1),'Visible','on');
        if isempty(drag), drawPoints(j); end
        if j==1 && ~crossOn, set([hx(j) hy(j)],'Visible','off'); end
    end
    function [j,q]=hit()
        j=0; q=[]; obj=hittest(f);
        for a=1:3
            if isequal(obj,ax(a)) || isequal(ancestor(obj,'axes'),ax(a))
                xy=ax(a).CurrentPoint; q=xy(1,1:2);
                if all(q>=.5) && q(1)<size(im(a).CData,2)+.5 && q(2)<size(im(a).CData,1)+.5
                    j=a; q=max([1 1],min(q,[size(im(a).CData,2) size(im(a).CData,1)]));
                end
                return
            end
        end
    end
    function down(~,~)
        if playing && ~isequal(hittest(f),playBtn), halt(); end
        if ~isempty(drag), return; end
        [j,q]=hit(); if j==0, return; end
        if modeID~=1 && (j~=1 || ~strcmp(f.SelectionType,'normal')), return; end
        if j>1
            if strcmp(f.SelectionType,'open'), choosePlane(planes(j)); return; end
            p(map(j,1:2))=round(q);
            refresh(); return
        end
        if strcmp(f.SelectionType,'alt')
            p(uv)=round(q); crossOn=true; refresh(); return
        elseif strcmp(f.SelectionType,'extend')
            beginPan(q,false); return
        elseif strcmp(f.SelectionType,'open'), return
        end
        if modeID==1
            beginPan(q,true); return
        elseif modeID==3
            p(uv)=round(q); next=pts; id=numel(pts)+1;
            while any(strcmp({pts.name},sprintf('P%d',id))), id=id+1; end
            next(end+1)=struct('name',sprintf('P%d',id),'xyz',p);
            changePoints(next,p); return
        end
        before=stack(p(depth)); last=q; points=q;
        swept=false(size(before)); drag='draw'; stroke(q);
    end
    function showRing(q)
        if tool.Value==1
            set(ring,'XData',nan,'YData',nan); return
        end
        t=linspace(0,2*pi,64); r=round(brush.Value);
        set(ring,'XData',q(1)+r*cos(t)/planeSP(2),'YData',q(2)+r*sin(t)/planeSP(1));
    end
    function stroke(q)
        if tool.Value==1
            if norm(points(end,:)-q)>.1, points(end+1,:)=q; end
            set(trail,'Color',colors(active,:),'XData',points(:,1),'YData',points(:,2));
            drawnow limitrate nocallbacks
            return
        end
        % Publish the actual mask at every sample, including mouse-down.
        [swept,preview,action]=clDab(before,swept,points(1,:),last,q,...
            round(brush.Value),planeSP,tool.Value);
        last=q; put(p(depth),preview);
        ink=colors(active,:);
        if strcmp(action,'Erase'), ink=[1 .32 .25]; end
        ring.Color=ink; showRing(q);
        hint.String=sprintf('%s    R %d %s',action,round(brush.Value),lengthUnit);
        paint(1);
        drawnow limitrate nocallbacks
    end
    function motion(~,~)
        if strcmp(drag,'pan')
            movePan(); return
        end
        [j,q]=hit();
        if j>0
            xyz=p; xyz(map(j,1:2))=round(q); probe(xyz);
        else
            readout.String='';
        end
        if j~=1
            set(ring,'XData',nan,'YData',nan);
            if ~isempty(drag), finish(); end
            return
        end
        if strcmp(drag,'draw')
            stroke(q);
        elseif modeID==2
            showRing(q);
        end
    end
    function up(~,~)
        if isempty(drag), return; end
        motion(); finish();
    end
    function finish()
        if isempty(drag), return; end
        kind=drag; drag='';
        if strcmp(kind,'pan')
            f.Pointer='arrow';
            if panClick && ~moved, p(uv)=round(anchor); crossOn=true; refresh(); end
            return
        end
        z=p(depth); set(trail,'XData',nan,'YData',nan);
        % Fill fully enclosed regions once per stroke, before undo bookkeeping.
        if tool.Value==1
            put(z,clFinish(before,swept,points,1));
        else
            put(z,clCloseBrush(before,swept,points(1,:),tool.Value));
        end
        commit(z,before);
    end
    function commit(z,old)
        now=stack(z);
        if ~isequal(old,now)
            undoStack{end+1}={active,z,old,now,planes(1)};
            if numel(undoStack)>40, undoStack(1)=[]; end
            redoStack={}; dirty=true;
        end
        refresh();
    end
    function history(forward)
        halt();
        if forward
            if isempty(redoStack), return; end
            entry=redoStack{end}; redoStack(end)=[]; undoStack{end+1}=entry; idx=4;
        else
            if isempty(undoStack), return; end
            entry=undoStack{end}; undoStack(end)=[]; redoStack{end+1}=entry; idx=3;
        end
        if entry{1}==0
            pts=entry{idx}; if modeID==1, p=entry{2}; end; syncList(numel(pts)); dirty=true; refresh(); return
        end
        active=entry{1}; roi.Value=active; z=entry{2};
        if modeID==1
            if planes(1)~=entry{5}, configure(entry{5}); end
            p(depth)=z(1);
        end
        put(z,entry{idx},entry{5}); dirty=true; refresh();
    end
    function wheel(~,ev)
        [j,q]=hit(); if j==0, return; end
        delta=ev.VerticalScrollCount;
        if j==1 && modeID==2 && tool.Value~=1 && ~strcmp(drag,'pan')
            brush.Value=min(30,max(1,round(brush.Value)-sign(delta)*min(3,ceil(abs(delta)))));
            brushText.String=sprintf('RADIUS    %d %s',brush.Value,lengthUnit);
            hint.String=sprintf('R %d %s  /  Esc to exit',brush.Value,lengthUnit);
            if strcmp(drag,'draw'), stroke(q); else, showRing(q); end
            return
        end
        if modeID~=1 || ~isempty(drag), return; end
        a=map(j,3); bounds=dims([2 1 3]);
        p(a)=max(1,min(bounds(a),p(a)+round(delta)));
        refresh();
    end
    function key(~,ev)
        if ~isempty(drag)
            if strcmp(ev.Key,'escape')
                if ~strcmp(drag,'pan'), put(p(depth),before); else, center=panOrigin; f.Pointer='arrow'; end
                drag=''; set(trail,'XData',nan,'YData',nan); refresh();
            end
            return
        end
        if any(strcmp(ev.Modifier,'control')) || any(strcmp(ev.Modifier,'command'))
            switch ev.Key
                case 'z', history(any(strcmp('shift',ev.Modifier)));
                case 'y', history(true);
                case 's', saveProject();
            end
            return
        end
        if modeID~=1 && any(strcmp(ev.Key,{'leftarrow','rightarrow','uparrow','downarrow','space','equal','hyphen','1','2','3'}))
            return
        end
        switch ev.Key
            case {'leftarrow','rightarrow'}
                halt(); p(depth)=min(count,max(1,p(depth)+2*strcmp(ev.Key,'rightarrow')-1));
                refresh(); return
            case {'uparrow','downarrow'}
                halt(); jumpFrame(frameID+2*strcmp(ev.Key,'uparrow')-1); return
            case 'space'
                togglePlay(); return
        end
        if ~isempty(f.CurrentObject) && isgraphics(f.CurrentObject,'uicontrol') && strcmp(f.CurrentObject.Style,'edit'), return; end
        switch ev.Key
            case 'openbracket', brush.Value=max(1,round(brush.Value)-1);
            case 'closebracket', brush.Value=min(30,round(brush.Value)+1);
            case 'x', crossOn=~crossOn;
            case 'h', helpBox(); return
            case '1', choosePlane(1); return
            case '2', choosePlane(2); return
            case '3', choosePlane(3); return
            case 'b', pick(1); return
            case 'c', pick(2); return
            case 'l', pick(3); return
            case 't', togglePanel(); return
            case 'escape', pick(1); return
            case 'equal', zoomBy(1); return
            case 'hyphen', zoomBy(-1); return
            otherwise, return
        end
        refresh();
    end
    function sliceChange(~,~)
        if modeID~=1, slider.Value=p(depth); return; end
        p(depth)=round(slider.Value); refresh();
    end
    function resetView(varargin)
        if modeID~=1, return; end
        center=(spanXY+1)/2; zoomFactor=1; refresh();
    end
    function windowPreset(varargin)
        table=[400 40;1500 -600;1800 400;80 40];
        if isempty(d.huMap)
            if preset.Value<5
                warndlg('Set HU calibration before using HU presets. Showing full intensity range.');
            end
            windowLabel.String='LOW  /  HIGH   (intensity)';
            if preset.Value<5, preset.Value=5; end
        else
            windowLabel.String='LOW  /  HIGH   (HU)';
        end
        if preset.Value==5
            if frameCount>1
                lo=double(min(d.cine(:))); hi=double(max(d.cine(:)));
            else
                lo=double(min(d.V(:))); hi=double(max(d.V(:)));
            end
            if ~isempty(d.huMap)
                lo=lo*d.huMap(1)+d.huMap(2); hi=hi*d.huMap(1)+d.huMap(2);
            end
            W=hi-lo; if W==0, W=1; end
            L=(hi+lo)/2;
        elseif preset.Value<5
            W=table(preset.Value,1); L=table(preset.Value,2);
        end
        showLimits();
    end
    function showLimits()
        widthBox.String=num2str(L-W/2,10); levelBox.String=num2str(L+W/2,10); refresh();
    end
    function windowEdit(~,~)
        lo=str2double(widthBox.String); hi=str2double(levelBox.String);
        if isreal(lo) && isreal(hi) && isfinite(lo) && isfinite(hi) && hi>lo
            W=hi-lo; L=(hi+lo)/2; preset.Value=6;
        else
            warndlg('Low must be smaller than High.');
        end
        showLimits();
    end
    function selectROI(~,~)
        active=roi.Value; refresh();
    end
    function newROI(~,~)
        halt();
        answer=inputdlg('Structure name','New ROI',1,{sprintf('ROI %d',numel(names)+1)});
        if isempty(answer) || isempty(strtrim(answer{1})), return; end
        active=numel(names)+1; names{active}=strtrim(answer{1});
        masks{active}=false(dims); colors(active,:)=palette(mod(active-1,size(palette,1))+1,:);
        set(roi,'String',names,'Value',active); dirty=true; refresh();
    end
    function renameROI(~,~)
        halt();
        answer=inputdlg('Structure name','Rename',1,names(active));
        if isempty(answer) || isempty(strtrim(answer{1})), return; end
        names{active}=strtrim(answer{1}); roi.String=names; dirty=true; refresh();
    end
    function colorROI(~,~)
        halt();
        c=uisetcolor(colors(active,:));
        if numel(c)==3, colors(active,:)=c; dirty=true; refresh(); end
    end
    function copyLayer(direction)
        z=p(depth); src=z+direction;
        if src<1 || src>count || ~any(stack(src),'all')
            warndlg('No contour on that adjacent slice.'); return
        end
        old=stack(z);
        put(z,old | stack(src)); commit(z,old);
    end
    function clearSlice(~,~)
        z=p(depth); old=stack(z);
        put(z,false(size(old))); commit(z,old);
    end
    function interpolate(~,~)
        halt();
        if ~exist('bwdist','file'), warndlg('Image Processing Toolbox required.'); return; end
        if abs(planeSP(1)-planeSP(2))>1e-5, warndlg('Interpolation requires square in-plane pixels.'); return; end
        used=find(arrayfun(@(ii)any(stack(ii),'all'),1:count));
        a=max(used(used<p(depth))); b=min(used(used>p(depth)));
        if isempty(a) || isempty(b) || any(used==p(depth))
            warndlg('Select an empty slice between two contours.'); return
        end
        z=a+1:b-1;
        if ~strcmp(questdlg(sprintf('Fill slices %d to %d?',z(1),z(end)),'Interpolation','Fill','Cancel','Cancel'),'Fill'), return; end
        old=stack(z);
        try
            put(z,clBetween(stack(a),stack(b),numel(z)));
            commit(z,old);
        catch err
            errordlg(err.message);
        end
    end
    function statistics(~,~)
        values=double(d.V(masks{active}));
        if isempty(values), warndlg('Empty ROI.'); return; end
        unit='intensity';
        if ~isempty(d.huMap)
            values=values*d.huMap(1)+d.huMap(2); unit='HU';
        end
        volume='Unknown spacing';
        if strcmp(lengthUnit,'mm')
            volume=sprintf('%.3f cm^3',numel(values)*prod(d.sp)/1000);
        end
        msgbox(sprintf('%s\n%d voxels\n%s\nMean %.3f %s\nSD %.3f %s',names{active},...
            numel(values),volume,mean(values),unit,std(values),unit),'3D ROI');
    end
    function render3D(~,~)
        if ~any(masks{active}(:)), warndlg('Empty ROI.'); return; end
        v=false(dims+2); v(2:end-1,2:end-1,2:end-1)=masks{active};
        surface=isosurface(single(v),.5);
        surface.vertices=(surface.vertices-2).*d.sp([2 1 3]);
        win=figure('Name',names{active},'Color',bg); a=axes('Parent',win);
        patch(a,surface,'FaceColor',colors(active,:),'EdgeColor','none');
        axis(a,'equal'); axis(a,'off'); view(a,3); camlight(a,'headlight'); lighting(a,'gouraud'); rotate3d(win,'on');
    end
    function ok=allowDiscard()
        ok=~dirty || strcmp(questdlg('Discard unsaved changes?','MIRA','Discard','Cancel','Cancel'),'Discard');
    end
    function closeApp(~,~)
        halt();
        finish(); if allowDiscard(), delete(f); end
    end
    function addLayer(pointsOnly)
        halt();
        if ~hasImage
            warndlg('Open a CT or project before adding annotations to it.'); return
        end
        if ~isempty(drag), return; end
        try
            layer=clAdd(d,frameID,frameCount,pointsOnly);
            if isempty(layer), return; end
            if pointsOnly
                next=pts;
                for jj=1:numel(layer.points)
                    item=layer.points(jj);
                    item.name=clUniqueName(item.name,{next.name});
                    next(end+1)=item;
                end
                changePoints(next,next(end).xyz); goPoint(); pick(3);
            else
                tmpNames=names; tmpColors=colors; tmpMasks=masks;
                first=numel(names)+1;
                for jj=1:numel(layer.masks)
                    tmpNames{end+1}=clUniqueName(layer.names{jj},tmpNames);
                    tmpMasks{end+1}=layer.masks{jj};
                    color=palette(mod(numel(tmpMasks)-1,size(palette,1))+1,:);
                    if isfield(layer,'colors') && all(layer.colors(jj,:)>=0 & layer.colors(jj,:)<=1)
                        color=layer.colors(jj,:);
                    end
                    tmpColors(end+1,:)=color;
                end
                masks=tmpMasks; names=tmpNames; colors=tmpColors;
                active=first; dirty=true;
                set(roi,'String',names,'Value',active);
                [~,z]=max(reshape(sum(sum(masks{active},1),2),[],1));
                [rows,cols]=find(masks{active}(:,:,z)); mid=ceil(numel(rows)/2);
                p=[cols(mid) rows(mid) z]; center=(spanXY+1)/2; zoomFactor=1;
                pick(2);
            end
        catch err
            errordlg(err.message,'Add annotations');
        end
    end
    function openData(kind)
        if ~isempty(drag), return; end
        halt();
        separate=false;
        if hasImage || dirty
            choice=questdlg('Open another image? Use + ROI or + Points to append annotations.',...
                'One image per window','New window','Replace','Cancel','New window');
            if ~any(strcmp(choice,{'New window','Replace'})), return; end
            separate=strcmp(choice,'New window');
            if ~separate && ~allowDiscard(), return; end
        end
        if kind==2
            file=uigetdir(pwd,'Single-frame CT folder');
            if isequal(file,0), return; end
        else
            filter='*.nii;*.nii.gz'; if kind==3, filter='*.mat'; end
            [file,folder]=uigetfile(filter);
            if isequal(file,0), return; end
            file=fullfile(folder,file);
        end
        try
            f.Pointer='watch'; drawnow nocallbacks
            if kind==3
                pr=clMat(file);
                if isempty(pr), f.Pointer='arrow'; return; end
            else
                pr=struct(); pr.data=clRead(file); pr.masks={}; pr.names={}; pr.colors=[];
            end
            if separate
                MIRA(pr);
            else
                initialize(pr.data,pr.masks,pr.names,pr.colors); hasImage=true;
            end
        catch err
            errordlg(err.message,'Could not load');
        end
        f.Pointer='arrow';
    end
    function saveProject(varargin)
        halt();
        project.version=1; project.data=d; project.data.points=pts; project.masks=masks; project.names=names; project.colors=colors;
        if frameCount>1
            project.version=2;
            frozen=states; frozen{frameID}=[];
            for it=1:numel(frozen)
                if isempty(frozen{it}), continue; end
                if isfield(frozen{it},'undo'), frozen{it}=rmfield(frozen{it},{'undo','redo'}); end
                if isequal(frozen{it}.names,{'ROI 1'}) && isequal(frozen{it}.colors,palette(1,:)) && ...
                        isempty(frozen{it}.points) && ~any(frozen{it}.masks{1}(:))
                    frozen{it}=[];
                end
            end
            project.data.annotations=frozen;
        end
        if writeFile('MIRA_project.mat',project,1), dirty=false; refresh(); end
    end
    function exportMask(nii)
        halt();
        if nii
            if isempty(d.A), warndlg('No verified spatial transform. Use MAT export.'); return; end
            if ~any(masks{active}(:)), warndlg('Empty ROI.'); return; end
            writeFile(sprintf('ROI_%02d_F%03d.nii',active,frameID),[],2);
        else
            out.frame=frameID; out.frameCount=frameCount;
            out.landmarks=clLandmarks(pts,d);
            out.names=names; out.colors=colors; out.affineRAS=d.A;
            out.huMap=d.huMap; out.spacingMM=[];
            if strcmp(lengthUnit,'mm'), out.spacingMM(d.order)=d.sp; end
            out.masks=cellfun(@(m)clNative(m,d),masks,'UniformOutput',false);
            writeFile(sprintf('MIRA_masks_F%03d.mat',frameID),out,3);
        end
    end
    function ok=writeFile(defaultName,payload,kind)
        ok=false; [~,~,suffix]=fileparts(defaultName);
        [file,folder]=uiputfile(['*' suffix],'Save as',defaultName);
        if isequal(file,0), return; end
        if kind==2 && isfile(fullfile(folder,file)), errordlg('Choose a new mask filename to avoid overwriting an image.'); return; end
        if ~endsWith(file,suffix,'IgnoreCase',true), errordlg(['Expected ' suffix]); return; end
        tmp=[tempname(folder) suffix];
        try
            switch kind
                case 1
                    project=payload; save(tmp,'project','-v7.3');
                case 2
                    clWrite(tmp,masks{active},d);
                case 3
                    save(tmp,'-struct','payload','-v7.3');
            end
            [ok,msg]=movefile(tmp,fullfile(folder,file),'f'); assert(ok,'%s',msg);
        catch err
            if isfile(tmp), delete(tmp); end
            errordlg(err.message,'Save failed');
        end
    end
    function helpBox(varargin)
        helpdlg({'Browse: choose a category, select a tool and click Open tool.',...
            '+ ROI and + Points append to the current frame. Open offers a new window.',...
            'Browse: click to locate. Press and drag to pan.',...
            'Open MAT or NIfTI: 3D or 4D. Left/right: slice. Up/down: frame.',...
            'Space: play/pause. Type the frame number and press Return.',...
            'Save project includes all frames. Mask exports are current frame only.',...
            'Click a view title or press 1/2/3. Hover any image to inspect values.',...
            'MAT: set Spacing and HU calibration from verified source parameters.',...
            'B Browse / C Contour / L Landmark / T collapse or expand tools.',...
            'Round brush: closed strokes fill on release. Open strokes keep their width.',...
            'Freehand outline: trace a shape to close on release. Esc cancels.',...
            'Browse: scroll changes slice. Contour: scroll changes radius. Esc to exit.',...
            'Browse: use - / + to zoom. Click the percentage to reset and recenter.',...
            'Landmark: click main image. Manage points on the left. Export all saves MAT.',...
            'Ctrl/Cmd + Z to undo, Ctrl/Cmd + Shift + Z to redo.',...
            'Select an empty slice between two contours to interpolate.',...
            'Save project includes the image. Research only.'},'MIRA');
    end
end
