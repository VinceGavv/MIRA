function [v,s,order,rev]=clOrient(v,A)
% Display rows posterior, columns left, slices superior.
B=A(1:3,1:3); scale=sqrt(sum(B.^2,1));
assert(all(isfinite(A(:))) && all(scale>0),'Invalid transform.');
U=B./scale;
[~,order]=max(abs(U([2 1 3],:)),[],2); order=order(:)';
T=[0 -1 0;-1 0 0;0 0 1];
assert(numel(unique(order))==3 && max(abs(abs(U(:,order))-abs(T)),[],'all')<1e-4,...
    'Oblique or sheared image. Reorient on an orthogonal grid first.');
rev=sum(U(:,order).*T,1)<0;
v=permute(v,[order 4]); s=scale(order);
for k=find(rev), v=flip(v,k); end
end
