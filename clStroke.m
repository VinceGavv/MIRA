function out = clStroke(mask,a,b,r,spacing,add)
% Exact swept disk in physical coordinates. Points are [column row].
s = spacing([2 1]);
lo = max([1 1],floor(min(a,b)-r./s));
hi = min([size(mask,2) size(mask,1)],ceil(max(a,b)+r./s));
ix = lo(1):hi(1); iy = lo(2):hi(2);
[x,y] = meshgrid((ix-a(1))*s(1),(iy-a(2))*s(2));
v = (b-a).*s;
t = max(0,min(1,(x*v(1)+y*v(2))/max(eps,sum(v.^2))));
inside = (x-t*v(1)).^2+(y-t*v(2)).^2 <= r^2;
out = mask;
patch = mask(iy,ix);
patch(inside) = add;
out(iy,ix) = patch;
end
