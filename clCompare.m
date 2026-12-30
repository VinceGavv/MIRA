function clCompare(A,B,c,kind,caption)
assert(isequal(size(A),size(B)),'Shape mismatch.');
isMask=strcmp(kind,'masks'); bg=[.06 .08 .11]; fg=[.66 .92 .89];
f=figure('Name',['Compare   /   ' caption],'NumberTitle','off','MenuBar','none',...
    'ToolBar','none','Color',bg,'Units','normalized','Position',[.05 .18 .9 .65]);
idx=c.index; limits=c.limits;
if isMask, limits=[0 1]; end
order=[2 1 3;1 3 2;2 3 1]; step=c.spacing(order(c.plane,:)); count=size(A,order(c.plane,3));
for k=1:3
    ax(k)=axes('Parent',f,'Position',[.018+(k-1)*.33 .19 .304 .62]); %#ok<AGROW>
end
modes={'B - A','Checkerboard','Blend 50%','A red / B cyan'};
mode=uicontrol(f,'Style','popupmenu','Units','normalized','Position',[.68 .9 .3 .064],...
    'String',modes,'Value',1+3*isMask,'Callback',@render);
label=uicontrol(f,'Style','text','Units','normalized','Position',[.015 .9 .63 .06],...
    'ForegroundColor',fg,'BackgroundColor',bg,'HorizontalAlignment','left','FontSize',11);
bar=uicontrol(f,'Style','slider','Units','normalized','Position',[.025 .103 .7 .043],...
    'Min',1,'Max',count,'Value',idx,'SliderStep',[1 min(10,count-1)]/(count-1),'Callback',@change);
uicontrol(f,'Style','pushbutton','Units','normalized','Position',[.75 .097 .22 .065],...
    'String','Save B as MAT','Callback',@saveB);
note=uicontrol(f,'Style','text','Units','normalized','Position',[.02 .012 .96 .06],...
    'ForegroundColor',fg,'BackgroundColor',bg,'HorizontalAlignment','left','FontSize',10);
f.WindowScrollWheelFcn=@scroll; render();
    function change(~,~)
        idx=round(bar.Value); render();
    end
    function scroll(~,event)
        idx=min(count,max(1,idx+event.VerticalScrollCount)); render();
    end
    function render(varargin)
        bar.Value=idx;
        a=double(clPlane(A,c.plane,idx)); b=double(clPlane(B,c.plane,idx));
        normed=@(v)max(0,min(1,(v-limits(1))/diff(limits)));
        x=normed(a); y=normed(b); delta=b-a; scale=max(abs(delta(:)));
        modeText=modes{mode.Value};
        switch mode.Value
            case 1
                r=delta/max(eps,scale);
                combined=cat(3,max(r,0),zeros(size(r)),max(-r,0));
                modeText=sprintf('B - A   |   blue -%.3g   red +%.3g',scale,scale);
            case 2
                [rr,cc]=ndgrid(1:size(a,1),1:size(a,2));
                tile=mod(floor((rr-1)/24)+floor((cc-1)/24),2)==1;
                combined=x; combined(tile)=y(tile);
            case 3, combined=(x+y)/2;
            case 4, combined=cat(3,x,y,y);
        end
        frames={x,y,combined}; captions={'A   /   Reference','B   /   Comparison',modeText};
        for j=1:3
            rgb=frames{j}; if ismatrix(rgb), rgb=repmat(rgb,1,1,3); end
            image(ax(j),rgb); axis(ax(j),'image'); axis(ax(j),'off');
            daspect(ax(j),[1./step(1:2) 1]); if c.plane~=1, ax(j).YDir='normal'; end
            title(ax(j),captions{j},'Color',fg,'FontSize',10,'Interpreter','none');
        end
        label.String=sprintf('Slice %d / %d     |     Shared window   %.4g to %.4g',idx,count,limits);
        roi=clPlane(c.roi,c.plane,idx); region=['ROI ' c.name];
        if ~any(roi(:)) || isMask, roi=true(size(a)); region='Full slice'; end
        if ~isMask && ~all(roi(:)) && any(roi(:))
            for j=1:2
                hold(ax(j),'on'); contour(ax(j),double(roi),[.5 .5],'LineColor',[.26 1 .79]); hold(ax(j),'off');
            end
        end
        note.String=sprintf('%s   |   mean A %.4g    B %.4g   |   SD A %.4g    B %.4g   |   bias %.4g    MAE %.4g    RMSE %.4g',...
            region,mean(a(roi)),mean(b(roi)),std(a(roi)),std(b(roi)),mean(delta(roi)),mean(abs(delta(roi))),sqrt(mean(delta(roi).^2)));
    end
    function saveB(~,~)
        [file,folder]=uiputfile('*.mat','Save in display array order','Comparison_B.mat');
        if isequal(file,0), return; end
        volume=B; spacing=c.spacing; spacingUnit=c.unit; valuesUnit=c.valuesUnit; %#ok<NASGU>
        if isMask, valuesUnit='binary'; end %#ok<NASGU>
        save(fullfile(folder,file),'volume','spacing','spacingUnit','valuesUnit','-v7.3');
    end
end
