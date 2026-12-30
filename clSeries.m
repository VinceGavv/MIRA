function d=clSeries(d)
% Keep the series in its stored numeric class. Only the active image needs
% to be single precision for the existing 3-D tools.
if ndims(d.V)==4
    d.cine=d.V;
    d.V=single(d.cine(:,:,:,1));
    d.currentFrame=1;
else
    d.V=single(d.V);
end
end
