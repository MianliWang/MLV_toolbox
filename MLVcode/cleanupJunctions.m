function cleanedJunctions = cleanupJunctions(Junctions, Thresh)
% cleanedJunctions = cleanupJunctions(Junctions, Thresh)
%       cleans up junctions by merging junctions that are within Thresh pixels of
%       each other, including links through intermediate detections.
% -----------------------------------------------------
% This file is part of the Mid Level Vision Toolbox: 
% http://www.mlvtoolbox.org
%
% Copyright Dirk Bernhardt-Walther
% University of Toronto, Toronto, Ontario, Canada, 2022
%
% Contact: dirk.walther@gmail.com
%------------------------------------------------------
%
% Input:
%   Junctions - as computed by detectJunctions
%   Thresh - the threshold for merging junctions (in pixels) default: 2
%
% Output:
%   cleanedJunctions - cleaned up and merged.

% -----------------------------------------------------
% This file is part of the Mid Level Vision Toolbox: 
% http://www.mlvtoolbox.org
%
% Copyright Dirk Bernhardt-Walther
% University of Toronto, Toronto, Ontario, Canada, 2022
%
% Contact: dirk.walther@gmail.com
%------------------------------------------------------


if nargin < 2
    Thresh=2;
end
Thresh2 = Thresh*Thresh;

% Proximity is undirected. Grow each connected component in either
% index direction without recursion or a dense adjacency matrix.
n = numel(Junctions);
if n < 2
    cleanedJunctions = Junctions;
    return;
end
positions = reshape([Junctions.position],2,n);
unvisited = true(1,n);
isolated = true(1,n);
queue = zeros(1,n);
equivalenceClasses = {};
for seed = 1:n
    if ~unvisited(seed)
        continue;
    end
    queue(1) = seed;
    unvisited(seed) = false;
    head = 1;
    tail = 1;
    while head <= tail
        j = queue(head);
        dx = positions(1,:) - positions(1,j);
        dy = positions(2,:) - positions(2,j);
        neighbors = find(unvisited & (dx.^2 + dy.^2 <= Thresh2));
        unvisited(neighbors) = false;
        queue(tail + (1:numel(neighbors))) = neighbors;
        tail = tail + numel(neighbors);
        head = head + 1;
    end
    if tail > 1
        isolated(queue(1:tail)) = false;
        equivalenceClasses{end+1} = queue(1:tail);
    end
end

% Preserve the convention of returning isolated junctions first.
cleanedJunctions = Junctions(isolated);

% now actually merge junctions that are in equivalence classes
for cl = 1:length(equivalenceClasses)
    thisClass = equivalenceClasses{cl};
    allPos = reshape([Junctions(thisClass).position],2,numel(thisClass))';
    thisJunct.position = mean(allPos,1); % use the center of mass between the junction points

    % combine contour segments
    thisJunct.contourIDs = [];
    thisJunct.segmentIDs = [];
    for j = 1:numel(thisClass)
        thisCont = Junctions(thisClass(j)).contourIDs;
        thisSegm = Junctions(thisClass(j)).segmentIDs;
        for s = 1:numel(thisCont)
            % make sure we don't already have this contour-segment combination
            if ~any((thisJunct.contourIDs == thisCont(s)) & (thisJunct.segmentIDs == thisSegm(s)))
                thisJunct.contourIDs(end+1) = thisCont(s);
                thisJunct.segmentIDs(end+1) = thisSegm(s);
            end
        end
    end
    cleanedJunctions(end+1) = thisJunct;
end
end
