function pr=clAttach(pr,pair)
d=pr.data;
frame=pair.frame;
if frame==0
    d.referenceMask=orientMask(pair.reference,d);
    focus=d.referenceMask;
    frame=1;
    if isscalar(pair.matches), frame=pair.matches; end
else
    pr.masks=cellfun(@(m)orientMask(m,d),pair.masks,'UniformOutput',false);
    pr.names=pair.names; pr.colors=hsv(numel(pr.names));
    pr.colors(1,:)=[.27 .87 .77]; focus=pr.masks{1};
    if isfield(pair,'colors')
        ok=all(pair.colors>=0 & pair.colors<=1,2);
        pr.colors(ok,:)=pair.colors(ok,:);
    end
end
d.currentFrame=frame; d.V=single(d.cine(:,:,:,frame));
% Start at the axial slice containing the largest part of the first mask.
[~,z]=max(reshape(sum(sum(focus,1),2),[],1));
[i,j]=find(focus(:,:,z)); mid=ceil(numel(i)/2);
d.startXYZ=[j(mid) i(mid) z];
pr.data=d; pr.version=2;
end

function m=orientMask(m,d)
m=permute(m,d.order);
for k=find(d.rev), m=flip(m,k); end
end
