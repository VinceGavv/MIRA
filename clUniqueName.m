function label=clUniqueName(base,used)
base=strtrim(char(base)); if isempty(base), base='Imported'; end
label=base; k=2;
while any(strcmpi(label,used)), label=sprintf('%s (%d)',base,k); k=k+1; end
end
