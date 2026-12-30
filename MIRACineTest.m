function MIRACineTest
% A small non-square ten-frame sequence; no patient data needed.
v=zeros(24,32,9,10,'int16');
for t=1:10
    v(7:14,5+t:10+t,:,t)=int16(10*t);
end
file=[tempname '.mat']; clean=onCleanup(@()delete(file)); %#ok<NASGU>
save(file,'v');
sel.name='v'; sel.opts={'2 3 1','0.8 0.9 3','1 0 1','HU'};
p=clMat(file,sel);
assert(p.data.currentFrame==1 && size(p.data.cine,4)==10);
for t=1:10
    assert(isequal(clNative(p.data.cine(:,:,:,t),p.data),v(:,:,:,t)));
end
project=p; project.version=2; project.data.currentFrame=6;
project.data.V=single(p.data.cine(:,:,:,6));
project.masks={project.data.V>0}; project.colors=[1 0 0]; project.names={'test'};
project.data.annotations=cell(1,10);
save(file,'project','-v7.3'); sel.name='project';
r=clMat(file,sel); assert(isequal(r,project));
checkKeys(v(:,:,:,1),1); checkKeys(v,10);
disp('PASS   3D/4D, ten frames, orientation, project, arrows and playback controls');
end

function checkKeys(data,n)
old=findall(groot,'Type','figure'); MIRA(data);
wins=findall(groot,'Type','figure'); f=wins(arrayfun(@(w)~any(w==old),wins));
assert(numel(f)==1);
guard=onCleanup(@()delete(f)); %#ok<NASGU>
box=findall(f,'Tag','FrameNumber'); play=findall(f,'Style','pushbutton','String','Play');
assert(strcmp(box.String,'1'));
press=@(key)feval(f.WindowKeyPressFcn,f,struct('Key',key,'Modifier',{{}}));
z=findall(f,'Style','slider','Max',9); assert(z.Value==5);
press('rightarrow'); assert(z.Value==6);
press('uparrow'); assert(strcmp(box.String,num2str(min(2,n))) && z.Value==6);
press('leftarrow'); assert(z.Value==5);
press('downarrow'); press('downarrow'); assert(strcmp(box.String,num2str(n)));
press('uparrow'); assert(strcmp(box.String,'1'));
for mode={'Contour','Landmark'}
    tool=findall(f,'Style','pushbutton','String',mode{1});
    feval(tool.Callback,tool,[]);
    assert(strcmp(z.Enable,'off') && strcmp(play.Enable,'off'));
    press('uparrow'); press('rightarrow'); press('space'); press('2');
    assert(strcmp(box.String,'1') && z.Value==5 && strcmp(play.String,'Play'));
    press('escape'); assert(strcmp(z.Enable,'on'));
end
if n==1
    assert(strcmp(play.Enable,'off')); return
end
box.String='10'; feval(box.Callback,box,[]); press('uparrow'); assert(strcmp(box.String,'1'));
press('downarrow'); assert(strcmp(box.String,'10'));
press('space'); assert(strcmp(play.String,'Pause'));
pause(.6); press('space'); assert(strcmp(play.String,'Play'));
assert(str2double(box.String)>=1 && str2double(box.String)<10);
end
