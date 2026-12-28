function indices = portableLineIndices(lines,source,target)
% One-based pixel indices in column-major order. Each row is independent.
% Repeated pixels are allowed here. The inverse mapping takes unique indices.
if isempty(lines)
    indices = zeros(0,1);
    return
end
validateattributes(lines,{'numeric'},{'2d','ncols',4,'finite','real'});
scale = double(target(:)') ./ double(source(:)');
xy = double(lines) .* [scale scale];
% Explicit half-away-from-zero rounding, also for scaled endpoints.
base = floor(abs(xy));
xy = sign(xy) .* (base + (abs(xy) - base >= 0.5));
part = cell(size(xy,1),1);
for k = 1:size(xy,1)
    p = xy(k,:);
    if p(1)==p(3) && p(2)==p(4), continue; end
    if min(p([1 3]))<1 || max(p([1 3]))>target(1) || ...
            min(p([2 4]))<1 || max(p([2 4]))>target(2)
        p = clipLine(p,target);
        if isempty(p), continue; end
    end
    steep = abs(p(4)-p(2)) > abs(p(3)-p(1));
    if steep
        p = p([2 1 4 3]);
    end
    if p(1) > p(3)
        p = p([3 4 1 2]);
    end
    dx = p(3)-p(1);
    dy = p(4)-p(2);
    a = p(1):p(3);
    b = p(2);
    if dx > 0
        b = b + sign(dy)*floor(((a-p(1))*abs(dy) + floor(dx/2))/dx);
    end
    if steep
        part{k} = (b-1)*target(2) + a;
    else
        part{k} = (a-1)*target(2) + b;
    end
end
indices = [part{:}]';
end

function p = clipLine(p,target)
% Clip each endpoint in turn. Intersect horizontal boundaries first,
% rounding displacement from the endpoint being clipped.
for k = 1:2
    original = p;
    for a = [2 1]
        if (p(a)<1 && p(a+2)<1) || (p(a)>target(a) && p(a+2)>target(a))
            p = [];
            return
        end
        bound = min(max(p(a),1),target(a));
        if p(a)==bound, continue; end
        b = 3-a;
        % If the first intersection missed the image, intersect the
        % original line again. Reusing a rounded point bends the line.
        step = (bound-original(a))*(p(b+2)-original(b))/(p(a+2)-original(a));
        p(b) = original(b) + sign(step)*floor(abs(step)+0.5);
        p(a) = bound;
    end
    p = p([3 4 1 2]);
end
end
