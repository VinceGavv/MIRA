function v=clValues(v,map)
v=single(v);
if ~isempty(map), v=v.*single(map(1))+single(map(2)); end
end
