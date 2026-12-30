function [intensity,hu]=clProbe(d,xyz)
v=double(d.V(xyz(2),xyz(1),xyz(3)));
intensity=v; hu=NaN;
if isfield(d,'dicomScale')
    a=find(d.order==3);
    ijk=xyz([2 1 3]); z=ijk(a);
    if d.rev(a), z=size(d.V,a)+1-z; end
    intensity=round((v-d.dicomScale(z,2))/d.dicomScale(z,1));
    hu=v;
elseif ~isempty(d.huMap)
    hu=v*d.huMap(1)+d.huMap(2);
end
end
