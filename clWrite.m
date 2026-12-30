function clWrite(path,m,d)
% Write uint8 NIfTI-1. Preserve both original spatial transforms when present.
m=clNative(m,d);
fid=fopen(path,'w',d.endian);
assert(fid>=0,'Unable to create mask.');
cleanup=onCleanup(@()fclose(fid));
fwrite(fid,zeros(352,1),'uint8');
if ~isempty(d.header)
    fseek(fid,0,'bof'); fwrite(fid,d.header,'uint8');
else
    put(0,348,'int32'); put(40,[3 size(m) 1 1 1 1],'int16');
    put(76,[1 sqrt(sum(d.A(1:3,1:3).^2,1)) 1 1 1 1],'single');
    put(123,2,'uint8'); put(254,1,'int16');
    put(280,d.A(1:3,:)','single'); put(344,[110 43 49 0],'uint8');
end
put(40,[3 size(m) 1 1 1 1],'int16');
put(4,zeros(1,35),'uint8');
put(56,zeros(1,3),'single'); put(68,[0 2 8],'int16');
put(108,[352 1 0],'single'); put(124,[1 0],'single');
put(140,zeros(1,112),'uint8'); put(328,zeros(1,16),'uint8');
fseek(fid,352,'bof');
assert(fwrite(fid,m,'uint8')==numel(m),'Incomplete mask write.');
clear cleanup
check=niftiread(path);
assert(isequal(uint8(m),check),'Mask read-back mismatch.');
    function put(offset,value,kind)
        assert(fseek(fid,offset,'bof')==0,'Header seek failed.');
        assert(fwrite(fid,value,kind)==numel(value),'Header write failed.');
    end
end
