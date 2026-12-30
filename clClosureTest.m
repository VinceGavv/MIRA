function clClosureTest
blank=false(80,100); path=[12 12;65 12;65 54;12 54;12 16];
for radius=[2 4 7]
    m=blank;
    for k=2:size(path,1)
        m=clStroke(m,path(k-1,:),path(k,:),radius,[1 1 1],true);
        if k==4
            assert(isequal(clCloseBrush(blank,m,path(1,:),2),m));
        end
    end
    filled=clCloseBrush(blank,m,path(1,:),2);
    assert(~m(30,30) && filled(30,30) && all(filled(m)) && ~filled(1,1));
    assert(isequal(clCloseBrush(filled,m,path(1,:),4),filled & ~m));
end
ring=blank; ring(10:30,10:30)=true; ring(11:29,11:29)=false;
old=ring; old(10:30,50:70)=ring(10:30,10:30); old(10,55:65)=false;
join=blank; join(10,54:66)=true;
out=clCloseBrush(old,join,[54 10],2);
assert(~out(20,20) && out(20,60));
out=clCloseBrush(ring,join,[54 10],2);
assert(~out(20,20) && out(10,60));
out=clCloseBrush(blank,ring | circshift(ring,[0 40]),[10 10],2);
assert(out(20,20) && out(20,60) && ~out(20,45));
disp('PASS   Open strokes, closed loops, multiple islands, protected holes and erase');
end
