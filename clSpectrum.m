function [P,fx,fy]=clSpectrum(a,xy)
% Single-ROI periodogram. Plane detrending, separable Hann window.
[h,w]=size(a); [x,y]=meshgrid(1:w,1:h);
B=[ones(numel(a),1) x(:) y(:)]; a=double(a(:));
a=reshape(a-B*(B\a),h,w);
win=(.5-.5*cos(2*pi*(0:h-1)'/(h-1)))*(.5-.5*cos(2*pi*(0:w-1)/(w-1)));
P=prod(xy)*abs(fftshift(fft2(a.*win))).^2/sum(win(:).^2);
fx=((0:w-1)-floor(w/2))/(w*xy(1)); fy=((0:h-1)-floor(h/2))/(h*xy(2));
end
