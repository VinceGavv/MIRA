function MIRAUITest
% Smoke test using the synthetic image only, no dialogs or file access.
old=findall(groot,'Type','figure');
MIRA
wins=findall(groot,'Type','figure');
f=wins(arrayfun(@(w)~any(w==old),wins));
assert(numel(f)==1);
cleanup=onCleanup(@()delete(f)); %#ok<NASGU>
for label={'Sagittal','Coronal','Axial'}
    button=findall(f,'Type','uicontrol','String',label{1});
    feval(button.Callback,button,[]);
    assert(button.Position(1)<.5);
end
run=findall(f,'Type','uicontrol','String','Open tool');
assert(strcmp(run.Visible,'on'));
groups={'Measure','Image analysis','Compare','Segmentation','Motion','Research'};
for k=1:numel(groups)
    assert(~isempty(findall(f,'Type','uimenu','Label',groups{k})));
end
tab=findall(f,'Type','uicontrol','String','Contour');
point=findall(f,'Type','uicontrol','String','Landmark');
browse=findall(f,'Type','uicontrol','String','Browse');
toggle=findall(f,'Type','uicontrol','String','<  Tools');
clearBtn=findall(f,'Type','uicontrol','String','Clear slice');
jump=findall(f,'Type','uicontrol','String','Go to selected');
assert(strcmp(clearBtn.Visible,'off') && strcmp(jump.Visible,'off'));
plusBtn=findall(f,'Tag','ZoomIn');
minusBtn=findall(f,'Tag','ZoomOut');
pct=findall(f,'Tag','ZoomReset');
panel=[minusBtn pct plusBtn];
feval(plusBtn.Callback,plusBtn,[]);
assert(strcmp(pct.String,'125%'));
feval(minusBtn.Callback,minusBtn,[]);
assert(strcmp(pct.String,'100%'));
feval(plusBtn.Callback,plusBtn,[]);
feval(tab.Callback,tab,[]);
assert(all(arrayfun(@(b)strcmp(b.Enable,'off'),panel)));
assert(strcmp(run.Visible,'off'));
assert(strcmp(clearBtn.Visible,'on') && strcmp(jump.Visible,'off'));
menus=findall(f,'Style','popupmenu');
assert(any(arrayfun(@(u)iscell(u.String) && strcmp(u.String{u.Value},'Round brush'),menus)));
feval(toggle.Callback,toggle,[]);
assert(strcmp(clearBtn.Visible,'off') && strcmp(tab.Visible,'on'));
assert(all(arrayfun(@(b)strcmp(b.Visible,'on'),panel)));
feval(point.Callback,point,[]);
assert(all(arrayfun(@(b)strcmp(b.Enable,'off'),panel)));
feval(minusBtn.Callback,minusBtn,[]);
assert(strcmp(pct.String,'125%'));
feval(toggle.Callback,toggle,[]);
assert(strcmp(clearBtn.Visible,'off') && strcmp(jump.Visible,'on'));
feval(browse.Callback,browse,[]);
assert(strcmp(clearBtn.Visible,'off') && strcmp(jump.Visible,'off'));
assert(all(arrayfun(@(b)strcmp(b.Enable,'on'),panel)));
feval(pct.Callback,pct,[]);
assert(strcmp(pct.String,'100%'));
disp('PASS   Initial browse state, tool tabs, collapsed sidebar');
end
