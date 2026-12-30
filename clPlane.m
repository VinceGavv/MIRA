function [a,subs,perm]=clPlane(v,id,z)
% Canonical array is row/column/slice. Each stack is screen row/column/depth.
orders=[1 2 3;3 1 2;3 2 1]; perm=orders(id,:);
subs={':',':',':'}; subs{perm(3)}=z;
a=permute(v(subs{:}),perm);
end
