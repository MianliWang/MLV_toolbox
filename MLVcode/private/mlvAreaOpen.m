function out = mlvAreaOpen(mask,minSize)
%MLVAREAOPEN Keep 8-connected foreground components of at least minSize.
if ~ismatrix(mask)
    error('MLV:InvalidMask','Expected a two-dimensional mask.');
end
validateattributes(minSize,{'numeric'},{'real','scalar','finite','integer','nonnegative'});
out = mask ~= 0;
count = nnz(out);
if minSize <= 1 || count == 0
    return
end
if minSize > count
    out(:) = false;
    return
end

% Number foreground pixels in scan order, with a zero frame to stop
% neighbors wrapping around between columns.
stride = size(out,1) + 2;
ids = zeros(size(out)+2,'uint32');
[r,c] = find(out);
pixels = r(:) + (c(:)-1)*size(out,1);
positions = r(:)+1 + c(:)*stride;
ids(positions) = 1:count;
directions = [1 stride-1 stride stride+1];
targets = ids(positions + directions);
[source,~,target] = find(targets);
if isempty(source)
    out(:) = false; % Only isolated pixels, and minSize exceeds one.
    return
end
adj = sparse(source,double(target),1,count,count);
% Unit diagonal gives a perfect matching. The irreducible blocks of the
% symmetric adjacency matrix are precisely the connected components.
[order,~,starts,~] = dmperm(adj + adj' + speye(count));
sizes = diff(starts);
keep = repelem(sizes >= minSize, sizes);
out(pixels(order(~keep))) = false;
end
