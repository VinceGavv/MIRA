function m=clNative(m,d)
for k=find(d.rev), m=flip(m,k); end
m=ipermute(m,d.order);
end
