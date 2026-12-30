function [swept,preview,action]=clDab(before,swept,start,a,b,r,sp,style)
% A zero-length segment paints the full initial disk.
swept=clStroke(swept,a,b,r,sp,true);
[preview,action]=clCombine(before,swept,start,style);
end
