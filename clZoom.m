function [z,center]=clZoom(z,center,point,factor,span)
% Preserve the image point under the pointer.
next=max(1,min(16,z*factor));
center=point+(center-point)*(z/next);
center=max([1 1],min(span,center));
z=next;
if z==1, center=(span+1)/2; end
end
