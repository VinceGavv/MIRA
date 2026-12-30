function d=clDemo
[x,y]=meshgrid(((1:256)-128.5)*1.4);
v=zeros(256,256,65,'single');
stream=RandStream('mt19937ar','Seed',12);
for k=1:65
    z=(k-33)*3;
    a=-1000*ones(size(x));
    body=(x/159).^2+(y/114).^2+(z/230)^2;
    a(body<1)=-93;
    a(body<.82)=39;
    a(((x+56)/65).^2+((y+18)/49).^2+(z/75)^2<1)=86;
    a(((x+65)/22).^2+((y+20)/16).^2+(z/32)^2<1)=22;
    a((x/25).^2+((y-61)/19).^2<1)=510;
    a((x/21).^2+((y-61)/15).^2<1)=173;
    a((x-16).^2+(y-24).^2<155)=166;
    a(((abs(x)-73)/24).^2+((y-38)/32).^2+(z/54)^2<1)=108;
    v(:,:,k)=single(a+randn(stream,size(a))*7);
end
d=struct('V',v,'sp',[1.4 1.4 3],'name','Synthetic phantom','order',1:3,...
    'rev',false(1,3),'A',[0 -1.4 0 178.5;-1.4 0 0 178.5;0 0 3 -96;0 0 0 1],...
    'header',uint8([]),'endian','ieee-le','unit','sim HU');
end
