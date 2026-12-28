function [D,IDX] = mlvDistance(boundary)
%MLVDISTANCE Euclidean distance and nearest true pixel, without toolboxes.
% On ties choose the smallest column-major index. Coordinates start at 1.
% Squared distances are exact integers until the final square root.

if ~ismatrix(boundary)
    error('MLV:InvalidMask','Expected a two-dimensional mask.');
end
mask = boundary ~= 0;
[h,w] = size(mask);
D = inf(h,w,'single');
IDX = zeros(h,w,'uint32');
columns = find(any(mask,1));
columns = columns(:);
if isempty(columns)
    return
end
if all(mask(:))
    D(:) = 0;
    IDX(:) = 1:numel(mask);
    return
end

% Vertical pass. Keep only columns containing at least one site.
rows = (1:h)';
above = rows .* mask(:,columns);
below = above;
below(below == 0) = 2*h+1;
below = flipud(cummin(flipud(below),1));
above = cummax(above,1);
useBelow = above == 0 | below - rows < rows - above;
nearest = above;
nearest(useBelow) = below(useBelow);
clear above below useBelow

% Horizontal pass. At each row the cost for an occupied column c is
% (x-c)^2 + vertical_distance^2. Keep the lower envelope of these
% parabolas on a stack per row, processing all rows in parallel.
count = numel(columns);
cost = (rows - nearest).^2 + columns'.^2;
sites = zeros(h,count);
starts = zeros(h,count);
top = rows;
sites(top) = 1;
starts(top) = -Inf;
for k = 2:count
    active = rows;
    first = zeros(h,1);
    while ~isempty(active)
        prior = sites(top(active));
        delta = cost(active,k) - cost(active + h*(prior-1));
        % First integer where k wins strictly. Equality favors prior.
        first(active) = floor(delta ./ (2*(columns(k)-columns(prior)))) + 1;
        active = active(first(active) <= starts(top(active)));
        top(active) = top(active) - h;
    end
    top = top + h;
    sites(top) = k;
    starts(top) = first;
end
for x = w:-1:1
    drop = starts(top) > x;
    while any(drop)
        top(drop) = top(drop) - h;
        drop = starts(top) > x;
    end
    k = sites(top);
    r = nearest(rows + h*(k-1));
    c = columns(k);
    D(:,x) = single(sqrt((r-rows).^2 + (c-x).^2));
    IDX(:,x) = uint32(r + h*(c-1));
end
end
