function t=clMetrics(a,b,sp,unit)
assert(isequal(size(a),size(b)) && any(a(:)) && any(b(:)),'Two nonempty matching masks required.');
n=nnz(a); m=nnz(b); k=nnz(a&b);
t=table(2*k/(n+m),k/(n+m-k),k/m,k/n,100*(m-n)/n,...
    'VariableNames',{'Dice','Jaccard','PrecisionB','RecallB','VolumeChangePct'});
t.HD95=NaN; t.ASSD=NaN; t.DistanceUnit={unit};
if isequal(a,b), t.HD95=0; t.ASSD=0; return; end
u=boundaryPoints(a,sp); v=boundaryPoints(b,sp);
if exist('knnsearch','file') && license('test','statistics_toolbox')
    [~,x]=knnsearch(v,u); [~,y]=knnsearch(u,v);
elseif size(u,1)*size(v,1)<=5e7
    x=nearest(u,v); y=nearest(v,u);
else
    warning('Surface distances skipped. Large masks require knnsearch.'); return
end
s=sort([x;y]); t.HD95=s(ceil(.95*numel(s))); t.ASSD=mean(s);
end
function pts=boundaryPoints(m,sp)
kernel=zeros(3,3,3); kernel(:,2,2)=1; kernel(2,:,2)=1; kernel(2,2,:)=1;
ids=find(m & convn(single(m),single(kernel),'same')<7);
[i,j,k]=ind2sub(size(m),ids); pts=[i(:) j(:) k(:)].*sp;
end
function x=nearest(u,v)
x=zeros(size(u,1),1);
batch=max(1,min(128,floor(1e6/size(v,1))));
for k=1:batch:size(u,1)
    idx=k:min(k+batch-1,size(u,1)); a=u(idx,:);
    ds=(a(:,1)-v(:,1)').^2+(a(:,2)-v(:,2)').^2+(a(:,3)-v(:,3)').^2;
    x(idx)=sqrt(min(ds,[],2));
end
end
