function MIRATest
% Noninteractive regression checks. No patient data used.
clBrushTest();
clClosureTest();
clViewTest();
m=false(40,60); s=[2 1 3];
m(12:28,20:40)=true;
island=[3 3;11 3;11 9;3 9;3 3];
two=clFinish(m,false(size(m)),island,1);
assert(two(6,7) && all(two(m)) && ~two(10,14));
loop=[15 16;25 16;25 24;15 24;15 16];
overlap=false(size(m)); overlap(16:24,15:25)=true;
cut=clFinish(m,overlap,loop,1);
assert(isequal(cut,m & ~overlap));
grow=clFinish(m,overlap,loop([2 3 4 1 2],:),1);
assert(isequal(grow,m | overlap));
assert(isequal(clCombine(m,overlap,[15 16],2),cut));
assert(isequal(clCombine(m,overlap,[25 16],2),grow));
assert(isequal(clCombine(m,overlap,[15 16],3),grow));
assert(isequal(clCombine(m,overlap,[25 16],4),cut));
assert(isequal(clFinish(m,overlap,[15 16;25 16],1),cut));
assert(isequal(clFinish(m,overlap,[25 16;15 16],1),grow));
assert(isequal(clFinish(false(size(m)),overlap,loop,1),overlap));
ld=struct('V',zeros(5,6,7),'order',[2 3 1],'rev',[true false true],'A',eye(4));
pt=clLandmarks(struct('name','P1','xyz',[4 2 3]),ld);
assert(isequal(pt.indexIJK,[5 4 4]) && isequal(pt.rasMM,[4 3 3]));
disp('PASS   Separate islands, start-dependent overlap, landmark coordinates');
a=clStroke(m,[30 20],[57 20],4,s,true);
assert(all(a(18:22,41:57),'all') && ~a(17,50) && all(a(m)));
b=clStroke(m,[3 20],[30 20],4,s,false);
assert(~any(b(18:22,20:30),'all') && b(17,24) && ~any(b(~m)));
c=clStroke(m,[1 1],[1 1],2,s,true);
assert(c(1,3) && c(2,1) && ~c(2,2));
v=reshape(1:120,[4 5 6]); orders=perms(1:3);
for j=1:6
    for k=0:7
        A=eye(4); A(1:3,orders(j,:))=diag((1:3).*(-1).^bitget(k,1:3));
        [w,~,d.order,d.rev]=clOrient(v,A);
        assert(isequal(clNative(w,d),v));
    end
end
disp('PASS   Stroke logic and 48 orientation round trips');
if exist('bwdist','file')
    t=clBetween(m,m,3);
    assert(isequal(t,repmat(m,1,1,3)));
    disp('PASS   Interpolation');
else
    disp('SKIP   Interpolation (bwdist unavailable)');
end
if exist('niftiread','file')
    folder=tempname; mkdir(folder);
    cleanup=onCleanup(@()rmdir(folder,'s')); %#ok<NASGU>
    file=fullfile(folder,'test.nii');
    d=clDemo(); mask=d.V>200; mask(1:5,9:11,3)=true;
    clWrite(file,mask,d);
    r=clRead(file);
    assert(isequal(logical(r.V),mask) && max(abs(r.A-d.A),[],'all')<1e-4);
    r.order=[2 1 3]; r.rev=[true true false];
    original=clNative(mask,r);
    assert(isequal(original,permute(flip(flip(mask,1),2),[2 1 3])));
    file2=fullfile(folder,'copy.nii');
    clWrite(file2,~mask,d);
    g=clRead(file2); clWrite(file,mask,g);
    assert(isequal(niftiread(file),uint8(mask)));
    disp('PASS   NIfTI data and sform');
else
    disp('SKIP   NIfTI (niftiread unavailable)');
end
end
