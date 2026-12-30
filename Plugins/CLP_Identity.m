function result=CLP_Identity(volume,context)
% Interface check only. No correction or trained model is included.
assert(isequal(size(volume),size(context.roi)));
result=volume;
end
