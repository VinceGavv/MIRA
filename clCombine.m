function [out,action]=clCombine(old,region,start,style)
% Always evaluate the entire candidate against the pre-drag mask.
inside=old(round(start(2)),round(start(1)));
if style==4 || (style<=2 && ~inside && any(old & region,'all'))
    out=old & ~region; action='Erase';
else
    out=old | region; action='Add';
end
end
