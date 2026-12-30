function out=clCloseBrush(old,swept,start,style)
% Detect enclosure from the painted footprint, never from endpoint distance.
% An explicit eraser remains subtractive even when the path closes.
if style==4
    out=old & ~swept;
    return
end
holes=enclosed(swept);
if any(holes(:))
    out=old | swept | holes;
    return
end
[out,action]=clCombine(old,swept,start,style);
if strcmp(action,'Add') && any(old(:))
    % Complete a loop drawn in several additive strokes. Protect earlier holes.
    fresh=enclosed(out);
    if any(fresh(:)) && any(old(:))
        out=out | (fresh & ~enclosed(old));
    end
end
end

function holes=enclosed(mask)
holes=false(size(mask));
rows=find(any(mask,2)); cols=find(any(mask,1));
if numel(rows)<3 || numel(cols)<3, return; end
iy=rows(1):rows(end); ix=cols(1):cols(end);
tile=mask(iy,ix);
if exist('imfill','file') && license('test','image_toolbox')
    holes(iy,ix)=imfill(tile,4,'holes') & ~tile;
else
    holes(iy,ix)=scanExterior(tile);
end
end

function inside=scanExterior(tile)
% Four-connected background. A free border lets exterior pixels communicate
% even when a stroke touches an image edge. Each run is queued only once.
[h,w]=size(tile);
free=true(h+2,w+2); free(2:end-1,2:end-1)=~tile;
runs=zeros(numel(free),3); head=1; tail=1;
runs(1,:)=[1 1 w+2]; free(1,:)=false;
while head<=tail
    row=runs(head,1); lo=runs(head,2); hi=runs(head,3); head=head+1;
    for y=[row-1 row+1]
        if y<1 || y>h+2, continue; end
        x=lo;
        while x<=hi
            if ~free(y,x), x=x+1; continue; end
            a=x; b=x;
            while a>1 && free(y,a-1), a=a-1; end
            while b<w+2 && free(y,b+1), b=b+1; end
            free(y,a:b)=false; tail=tail+1;
            runs(tail,:)=[y a b]; x=b+1;
        end
    end
end
inside=free(2:end-1,2:end-1);
end
