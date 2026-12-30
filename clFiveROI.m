function clFiveROI(d,c)
% Axial five-disk placement with a preview, no change to the working masks.
z=c.xyz(3); frame=double(clValues(d.V(:,:,z),c.huMap)); [h,w]=size(frame);
f=figure('Name','Five ROI phantom check','NumberTitle','off','MenuBar','none','Color',[.07 .09 .12]);
ax=axes('Parent',f,'Position',[.06 .1 .88 .78]);
imagesc(ax,frame,c.limits); axis(ax,'image'); daspect(ax,[1./c.spacing([2 1]) 1]);
colormap(ax,gray(256)); hold(ax,'on'); axis(ax,'off');
title(ax,'Click phantom center on axial slice','Color','w');
try
    [x,y,key]=ginput(1);
catch
    return
end
if isempty(key) || key~=1, close(f); return; end
r0=min([h w].*c.spacing(1:2));
args=inputdlg({['ROI radius (' c.unit ')'],['Center to peripheral ROI (' c.unit ')'],...
    'First axial slice','Last axial slice'},'Five circular ROIs',1,...
    {num2str(.025*r0),num2str(.18*r0),num2str(z),num2str(z)});
if isempty(args), close(f); return; end
v=str2double(args); radius=v(1); offset=v(2); first=v(3); last=v(4);
assert(all(isfinite(v)) && isreal(v) && radius>0 && offset>2*radius && first>=1 && last<=size(d.V,3) && ...
    first<=last && first==fix(first) && last==fix(last),'Check radii, separation and slice limits.');
centers=[x y]+offset*[0 0;0 -1;1 0;0 1;-1 0]./c.spacing([2 1]);
labels={'Center','Top','Right','Bottom','Left'};
disk=clDisks([h w],centers,radius,c.spacing);
for k=1:5
    contour(ax,double(disk(:,:,k)),[.5 .5],'LineColor',[.2 1 .8],'LineWidth',1.6);
    text(ax,centers(k,1),centers(k,2),labels{k},'Color','y','HorizontalAlignment','center');
end
title(ax,sprintf('Preview at Z = %d   |   Fixed centers for slices %d to %d',z,first,last),'Color','w');
drawnow
if ~strcmp(questdlg('Confirm all disks are within the uniform material over the requested range.',...
        'Review placement','Compute','Cancel','Cancel'),'Compute'), return; end
rows=cell(5*(last-first+1),11);
for j=first:last
    a=clValues(d.V(:,:,j),c.huMap);
    for k=1:5
        val=double(a(disk(:,:,k)));
        rows{5*(j-first)+k,1}=labels{k};
        rows(5*(j-first)+k,2:end)={j,centers(k,1),centers(k,2),radius,c.unit,numel(val),mean(val),std(val),c.valuesUnit,offset};
    end
end
t=cell2table(rows,'VariableNames',{'ROI','Z','X','Y','Radius','LengthUnit','Pixels','Mean','SD','ValuesUnit','Offset'});
clShowTable(t,'Five ROI | raw sample SD per axial slice');
end
