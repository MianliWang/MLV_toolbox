function result = mlvThin(mask)
%MLVTHIN Directional thinning for the opt-in portable medial axis.
% Haralick & Shapiro, Computer and Robot Vision, Vol. I (1992), pp. 170-171.
% Eight hit-or-miss passes with zero padding. The order was checked against
% R2025b bwmorph(...,'skel',Inf) on generated binary masks.

if ~ismatrix(mask) || isempty(mask)
    error('MLV:InvalidMask','Expected a nonempty two-dimensional mask.');
end
out = false(size(mask) + 2);
out(2:end-1,2:end-1) = mask ~= 0;
stride = size(out,1);
n = -1; s = 1; e = stride; w = -stride;
nw = n+w; ne = n+e; sw = s+w; se = s+e;
% Each row lists the neighbors that must be present, then absent.
rules = {
    [nw n ne], [se s sw]
    [n e],     [s sw w]
    [sw w nw], [ne e se]
    [w n],     [e se s]
    [ne e se], [sw w nw]
    [s w],     [n ne e]
    [se s sw], [nw n ne]
    [e s],     [w nw n]
};
active = find(out);
while ~isempty(active)
    previous = numel(active);
    for pass = 1:size(rules,1)
        % Simultaneous within each pass, sequential between directions.
        discard = true(size(active));
        for offset = rules{pass,1}
            discard = discard & out(active + offset);
        end
        for offset = rules{pass,2}
            discard = discard & ~out(active + offset);
        end
        out(active(discard)) = false;
        active(discard) = [];
    end
    if numel(active) == previous
        break
    end
end
result = out(2:end-1,2:end-1);
end
