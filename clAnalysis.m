function clAnalysis(cmd,d,c,masks,names)
v=clValues(clPlane(d.V,c.plane,c.index),c.huMap);
orders=[2 1;1 3;2 3]; xy=c.spacing(orders(c.plane,:)); units=c.valuesUnit;
switch cmd
    case 'Landmark distances'
        pts=c.landmarks; assert(numel(pts)>1,'Place at least two landmarks.');
        pairs=nchoosek(1:numel(pts),2); coords=vertcat(pts.xyz).*c.spacing([2 1 3]);
        delta=coords(pairs(:,2),:)-coords(pairs(:,1),:); labels={pts.name}';
        clShowTable(table(labels(pairs(:,1)),labels(pairs(:,2)),sqrt(sum(delta.^2,2)),...
            'VariableNames',{'From','To',['Distance_' c.unit]}),cmd); return
    case 'ROI histogram'
        values=clValues(d.V(c.roi),c.huMap);
        assert(~isempty(values),'Select a nonempty ROI.');
        figure('Name',c.name,'NumberTitle','off'); histogram(values,80);
        xlabel(units); ylabel('Voxel count'); title(sprintf('3D ROI   |   Mean %.3g   SD %.3g',mean(double(values)),std(double(values)))); return
    case {'All ROI statistics','Slice statistics'}
        rows=cell(0,9);
        for k=1:numel(masks)
            if strcmp(cmd,'Slice statistics')
                n=size(d.V,3);
                for z=1:n
                    m=masks{k}(:,:,z); if ~any(m(:)), continue; end
                    a=d.V(:,:,z); rows(end+1,:)=summaryRow(names{k},z,a(m),c); %#ok<AGROW>
                end
            else
                rows(end+1,:)=summaryRow(names{k},NaN,d.V(masks{k}),c); %#ok<AGROW>
            end
        end
        assert(~isempty(rows),'No annotated axial slices.');
        clShowTable(cell2table(rows,'VariableNames',{'ROI','AxialZ','Voxels','Mean','SD','Min','Max','Unit','Volume_cm3'}),cmd); return
end
switch cmd
    case 'Angle', n=3; tip='Click 3 points. The second is the vertex.';
    case 'Polygon area', n=Inf; tip='Click vertices, then press Return.';
    case '2D noise spectrum', n=2; tip='Select opposite corners of a uniform patch (at least 16 x 16).';
    otherwise, n=2; tip='Click two endpoints.';
end
w=figure('Name',cmd,'NumberTitle','off','Color',[.07 .09 .12],'MenuBar','none','ToolBar','none');
a=axes(w,'Position',[.05 .08 .9 .82]);
imagesc(a,v,c.limits); colormap(a,gray(256)); axis(a,'image'); daspect(a,[1./xy 1]);
if c.plane~=1, a.YDir='normal'; end
axis(a,'off'); hold(a,'on'); title(a,tip,'Color','w');
pts=zeros(0,2); path=plot(a,nan,nan,'o-','Color',[.3 1 .82],'LineWidth',1.4);
while size(pts,1)<n
    try
        [x,y,button]=ginput(1);
    catch
        return
    end
    if isempty(button), break; end
    if button==27, close(w); return; end
    if button~=1 || x<1 || x>size(v,2) || y<1 || y>size(v,1), continue; end
    pts(end+1,:)=[x y]; %#ok<AGROW>
    set(path,'XData',pts(:,1),'YData',pts(:,2));
end
if size(pts,1)<min(n,3), close(w); return; end
q=pts.*xy;
switch cmd
    case 'Distance'
        result=sprintf('Distance   %.3f %s',norm(q(2,:)-q(1,:)),c.unit);
    case 'Angle'
        u=q(1,:)-q(2,:); b=q(3,:)-q(2,:);
        assert(norm(u)*norm(b)>0,'Choose distinct points.');
        result=sprintf('Angle   %.2f degrees',atan2d(abs(det([u;b])),dot(u,b)));
    case 'Polygon area'
        plot(a,pts([end 1],1),pts([end 1],2),'-','Color',[.3 1 .82]);
        result=sprintf('Area   %.3f %s^2',polyarea(q(:,1),q(:,2)),c.unit);
    case 'Line profile'
        len=norm(q(2,:)-q(1,:)); t=linspace(0,1,ceil(2*norm(diff(pts)))+2)';
        sample=pts(1,:)+t.*diff(pts);
        values=interp2(double(v),sample(:,1),sample(:,2),'linear');
        figure('Name',cmd,'NumberTitle','off'); plot(t*len,values,'LineWidth',1.5); grid on
        xlabel(['Distance (' c.unit ')']); ylabel(units);
        clShowTable(table(t*len,values,'VariableNames',{['Distance_' c.unit],unitsName(units)}),cmd);
        result=sprintf('Profile   %.3f %s',len,c.unit);
    case '2D noise spectrum'
        lo=round(min(pts)); hi=round(max(pts));
        patch=double(v(lo(2):hi(2),lo(1):hi(1)));
        assert(min(size(patch))>=16,'Patch too small.');
        delete(path); rectangle(a,'Position',[lo hi-lo],'EdgeColor','y');
        [P,fx,fy]=clSpectrum(patch,xy);
        figure('Name','Single patch periodogram','NumberTitle','off');
        imagesc(fx,fy,log10(P+eps)); axis xy image; colorbar
        xlabel(['cycles/' c.unit]); ylabel(['cycles/' c.unit]);
        title('log10 power density | single patch, exploratory');
        result=sprintf('Patch SD  %.3g %s   |   %d x %d',std(patch(:)),units,size(patch));
end
title(a,result,'Color','w');
end
function row=summaryRow(name,z,v,c)
x=double(clValues(v,c.huMap)); volume=NaN;
if strcmp(c.unit,'mm'), volume=numel(x)*prod(c.spacing)/1000; end
stats=nan(1,4);
if ~isempty(x), stats=[mean(x) std(x) min(x) max(x)]; end
row={name,z,numel(x),stats(1),stats(2),stats(3),stats(4),c.valuesUnit,volume};
end
function s=unitsName(u)
s=matlab.lang.makeValidName(u);
end
