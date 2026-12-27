function Junctions = detectJunctions(vecLD,AE, RE)
% Junctions = detectJunctions(vecLD,AE,RE)
%       detects any junctions between contours in the vectorized line drawing
%       vecLD.
%
% Input: 
%    vecLD: the vectorized line drawing
%    AE: absolute epsilon for detecting junctions across gaps 
%        (default: 1 pixel)
%    RE: relative epsilon for detecting junctions across gaps as a fraction
%        of the participating line segment (default: 0.3)
%    For the junciton detection, the minimum of the two epsilon measures is
%    used.
%
% Output:
%    Junctions: a vector of structs with the following fields:
%               position - the [x,y] coordinates of the junction point
%               contourIDs - a vector with the indices of the contours
%               participating in this junction - this will always be two as
%               an output of this function. See cleanupJunctions for more.
%               segmentIDs - a vector with the indices to the line segments
%               within the participating contours.
%
% See also computeJunctions

% -----------------------------------------------------
% This file is part of the Mid Level Vision Toolbox: 
% http://www.mlvtoolbox.org
%
% Copyright Dirk Bernhardt-Walther
% University of Toronto, Toronto, Ontario, Canada, 2022
%
% Contact: dirk.walther@gmail.com
%------------------------------------------------------


% parameters for heuristic detection
if nargin < 3
    RE = 0.3; % relative epsilon - the same relative to the lentgh of a segment - the stricter of the two criteria will be applied
end
if nargin < 2
    AE = 1; % absolute epsilon to accept two lines as "intersecting" even when they may be seprated by 0 pixels
end

if ~isfield(vecLD,'contourLengths')
    vecLD = computeLength(vecLD);
end
Junctions = struct('position',{},'contourIDs',{},'segmentIDs',{});

% Concatenate eligible segments in contour order. A pair is considered
% exactly once, and segments within the same contour are never compared.
eligible = find(vecLD.contourLengths(1:vecLD.numContours) >= AE);
if numel(eligible) < 2
    return;
end
segments = cellfun(@double,vecLD.contours(eligible),'UniformOutput',false);
lines = vertcat(segments{:});
n = size(lines,1);
if n == 0
    return;
end
contourID = zeros(n,1);
segmentID = zeros(n,1);
offset = 0;
for c = eligible(:)'
    count = size(vecLD.contours{c},1);
    idx = offset + (1:count);
    contourID(idx) = c;
    segmentID(idx) = 1:count;
    offset = offset + count;
end

% lineIntersection limits the extension on each axis to at most AE on
% each segment. Disjoint padded boxes cannot meet. Keep the exact gap
% and endpoint tests in lineIntersection for all remaining candidates.
padding = AE + 8 * eps(max(1,max(abs(lines(:)))));
lo = min(lines(:,1:2),lines(:,3:4)) - padding;
hi = max(lines(:,1:2),lines(:,3:4)) + padding;
for q = 1:n
    refs = find(contourID > contourID(q) & ...
                lo(:,1) <= hi(q,1) & hi(:,1) >= lo(q,1) & ...
                lo(:,2) <= hi(q,2) & hi(:,2) >= lo(q,2));
    for r = refs(:)'
        pos = lineIntersection(lines(q,:),lines(r,:),RE,AE);
        if ~isempty(pos)
            k = numel(Junctions) + 1;
            Junctions(k).position = pos;
            Junctions(k).contourIDs = [contourID(q),contourID(r)];
            Junctions(k).segmentIDs = [segmentID(q),segmentID(r)];
        end
    end
end
