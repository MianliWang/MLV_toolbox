function vecLD = mergeLineSegments(vecLD,threshParam)
% vecLD = mergeLineSegments(vecLD,threshParam)
% Merge individual line segments into longer line segments.
% Think of it smoothing along line segments.
%
% Input:
%   vecLD - vectorized line drawing with contours that contain many short
%           segments. Segments will be combined if they are collinear. 
%   threshParam - maximum distance (in pixels) for two line segments to merge.
%   
% Output:
%   vecLD - vectorized line drawing with the merged contours.

% -----------------------------------------------------
% This file is part of the Mid Level Vision Toolbox: 
% http://www.mlvtoolbox.org
%
% Copyright Morteza Rezanejad
% University of Toronto, Toronto, Ontario, Canada, 2022
%
% Contact: Morteza.Rezanejad@gmail.com
%------------------------------------------------------

validateattributes(threshParam,{'numeric'},{'scalar','real','finite','nonnegative'});
threshold = double(threshParam);
merged = cell(size(vecLD.contours));
for c = 1:vecLD.numContours
    merged{c} = mergeRuns(double(vecLD.contours{c}),threshold);
end

% Retain drawing metadata. Old measurements refer to different segments.
metadata = {'originalImage','imsize','lineMethod'};
vecLD = rmfield(vecLD,setdiff(fieldnames(vecLD),metadata));
vecLD.contours = removeDuplicates(merged);
vecLD.numContours = numel(vecLD.contours);
end

function merged = mergeRuns(lines,threshold)
if isempty(lines)
    merged = zeros(0,4);
    return
end
if size(lines,1)==1
    merged = lines;
    return
end
% A contour can contain pen lifts. Fit each connected run independently
% so no segment is drawn across a gap.
breaks = find(any(lines(1:end-1,3:4) ~= lines(2:end,1:2),2));
bounds = [0; breaks(:); size(lines,1)];
merged = zeros(size(lines));
count = 0;
for k = 1:numel(bounds)-1
    first = bounds(k)+1;
    last = bounds(k+1);
    points = [lines(first:last,1:2); lines(last,3:4)];
    n = size(points,1);
    start = 1;
    while start < n
        stop = start+2;
        while stop < n-1 && getDistanceFromLineSegment(points(start:stop,:)) <= threshold
            stop = stop+1;
        end
        % As in fitLineSegments, fold the last two points into the tail.
        if stop >= n-1
            finish = n;
        else
            finish = stop-1;
        end
        count = count+1;
        merged(count,:) = [points(start,:) points(finish,:)];
        start = finish;
    end
end
merged = merged(1:count,:);
end

function contours = removeDuplicates(contours)
% Compare both endpoints of every segment, including disjoint runs.
% Empty contours have no nearby candidates and keep their input positions.
n = numel(contours);
if n < 2, return; end
points = cell(n,1);
bounds = nan(n,4);
lengths = zeros(n,1);
for k = 1:n
    lines = contours{k};
    if isempty(lines), continue; end
    xy = [lines(:,1:2); lines(:,3:4)];
    points{k} = xy;
    bounds(k,:) = [min(xy,[],1) max(xy,[],1)];
    step = lines(:,3:4)-lines(:,1:2);
    % Sum shortest first in both languages. Reversing a contour must not
    % break a true tie through floating-point reduction order.
    total = cumsum(sort(sqrt(step(:,1).^2+step(:,2).^2)));
    lengths(k) = total(end);
end
% Longest first, later contour first for equal lengths. Never let a
% rejected duplicate remove a survivor: proximity is not transitive.
[~,order] = sortrows([lengths (1:n)'],[-1 -2]);
pending = true(n,1);
keep = false(n,1);
for i = order'
    if ~pending(i), continue; end
    pending(i) = false;
    keep(i) = true;
    nearby = pending & all(abs(bounds-bounds(i,:)) < 1,2);
    for j = find(nearby)'
        if covered(points{i},points{j}) && covered(points{j},points{i})
            pending(j) = false;
        end
    end
end
contours = contours(keep);
end

function yes = covered(a,b)
% Require a strictly subpixel neighbour for every point, in both
% directions at the call site. Bound memory even for long contours.
yes = true;
for k = 1:size(a,1)
    dx = b(:,1)-a(k,1);
    dy = b(:,2)-a(k,2);
    if ~any(sqrt(dx.*dx + dy.*dy) < 1)
        yes = false;
        return
    end
end
end
