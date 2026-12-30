function MIRAResearchTest
a=false(14,15,9); a(4,5,3)=true; b=false(size(a)); b(4,5,5)=true;
t=clMetrics(a,b,[1 1 2.5],'mm');
assert(t.Dice==0 && t.HD95==5 && t.ASSD==5);
t=clMetrics(a,a,[1 1 2.5],'mm'); assert(t.Dice==1 && t.HD95==0);
t=clMetrics(a,a|b,[1 1 2.5],'mm'); assert(abs(t.Dice-2/3)<1e-10 && t.RecallB==1);
[x,y]=meshgrid(1:32,1:24);
[P,fx,fy]=clSpectrum(x+3*y,[.5 1]); assert(max(P(:))<1e-18);
assert(abs(fx(2)-fx(1)-1/16)<1e-8 && abs(fy(2)-fy(1)-1/24)<1e-8);
assert(isequal(clValues([1 2],[2 -1]),single([1 3])));
m=clDisks([101 101],[51 51;51 31;81 51;51 71;21 51],6,[2 1 1]);
assert(nnz(m(51,:,1))==13 && nnz(m(:,51,1))==7 && max(sum(m,3),[],'all')==1);
d=clDemo(); c=clDemoContext(d);
prior=path; cleanup=onCleanup(@()path(prior)); %#ok<NASGU>
addpath(fullfile(fileparts(mfilename('fullpath')),'Plugins'));
assert(isequal(CLP_Identity(d.V,c),d.V));
disp('PASS   Metrics, spectrum, scaling, disks and identity plugin');
end
