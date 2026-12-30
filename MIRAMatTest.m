function MIRAMatTest
file=[tempname '.mat'];
cleanup=onCleanup(@()delete(file)); %#ok<NASGU>
CT=reshape(int16(-60:59),[4 5 6]);
series=cat(4,CT,CT+10);
save(file,'CT','series');
sel.name='CT'; sel.opts={'1 2 3','','0 0 0','intensity'};
p=clMat(file,sel);
assert(isequal(p.data.V,single(CT)) && ~p.data.spacingKnown && isempty(p.data.A));
sel.name='series'; sel.frame=2; sel.opts={'2 3 1','0.7 0.8 2','1 0 1','HU'};
p=clMat(file,sel);
assert(isequal(p.data.sp,[0.8 2 0.7]));
assert(isequal(clNative(p.data.V,p.data),single(series(:,:,:,2))));
project=p; project.masks={p.data.V>0}; project.names={'test'}; project.colors=[0 1 0];
save(file,'project','-v7.3');
sel.name='project'; restored=clMat(file,sel);
assert(isequal(restored,project));
disp('PASS   MAT volume, 4D frame, orientation and project');
end
