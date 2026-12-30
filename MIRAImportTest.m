function MIRAImportTest
d=clDemo();
assert(clGridCheck(d,d,size(d.V)));
other=d; other.A(1,4)=other.A(1,4)+3;
expectError(@()clGridCheck(d,other,size(d.V)));
expectError(@()clGridCheck(d,d,size(d.V)+1));
other=d; other.A=[]; other.sp(3)=d.sp(3)+.25;
expectError(@()clGridCheck(d,other,size(d.V)));
other.sp=d.sp; assert(~clGridCheck(d,other,size(d.V)));
m=zeros(16,16,3,'uint64'); m(1,1,1)=bitshift(uint64(1),63);
m(1,2,1)=m(1,1,1)+uint64(1);
assert(numel(clLabelCodes(m))==2);
expectError(@()clLabelCodes(single(m).*.001-5));
expectError(@()clLabelCodes(reshape(0:799,10,10,8)));
assert(strcmp(clUniqueName('ROI 1',{'ROI 1','ROI 1 (2)'}),'ROI 1 (3)'));
[z,c]=clZoom(1,[50 50],[40 60],2,[99 99]);
assert(z==2 && isequal(c,[45 55]));
[z,c]=clZoom(z,c,[40 60],.5,[99 99]);
assert(z==1 && isequal(c,[50 50]));
disp('PASS   Geometry, label codes, name collisions and zoom anchor');
end
function expectError(fn)
caught=false;
try
    fn();
catch
    caught=true;
end
assert(caught);
end
