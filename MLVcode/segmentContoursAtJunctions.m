function newLD = segmentContoursAtJunctions(vecLD)
% newLD = segmentContoursAtJunctions(vecLD)
%   Creates a new line drawing with the contours segmented into separate 
%   contours at junctions. That is, the new contours will terminate at 
%   junction points and not run through them. Otherwise, the new drawing 
%   is identical to the old one.
%
% Input:
%   vecLD - a vectorized line drawings with Junctions already computed. If
%           there is no field called "junctions", they will be computed.
%
% Output:
%   newLD - the new line drawing with contours split at the junctions.

% -----------------------------------------------------
% This file is part of the Mid Level Vision Toolbox: 
% http://www.mlvtoolbox.org
%
% Copyright Dirk Bernhardt-Walther
% University of Toronto, Toronto, Ontario, Canada, 2022
%
% Contact: dirk.walther@gmail.com
%------------------------------------------------------

if ~isfield(vecLD,'junctions')
    vecLD = computeJunctions(vecLD);
end

% prepare the new data structure
newLD.originalImage = vecLD.originalImage;
newLD.imsize = vecLD.imsize;
newLD.lineMethod = vecLD.lineMethod;
newLD.numContours = 0;
newLD.contours = {};

% Index the cuts once. Preserve detector order for equal distances.
cuts = cell(1,vecLD.numContours);
for j = 1:numel(vecLD.junctions)
    hit = vecLD.junctions(j);
    for k = 1:numel(hit.contourIDs)
        c = hit.contourIDs(k);
        cuts{c}(end+1,:) = [hit.segmentIDs(k), double(hit.position(:)')];
    end
end
for c = 1:vecLD.numContours
    if isempty(cuts{c})
        newLD.contours{end+1} = vecLD.contours{c};
        continue
    end
    lines = double(vecLD.contours{c});
    ids = cuts{c}(:,1);
    points = cuts{c}(:,2:3);
    distances = sum((points-lines(ids,1:2)).^2,2);
    [~,order] = sortrows([ids distances],[1 2]);
    at = 1;
    piece = zeros(0,4);
    for seg = 1:size(lines,1)
        start = lines(seg,1:2);
        finish = lines(seg,3:4);
        hasCut = false;
        while at <= numel(order) && ids(order(at)) == seg
            point = points(order(at),:);
            if any(start ~= point)
                piece(end+1,:) = [start point];
            end
            if ~isempty(piece)
                newLD.contours{end+1} = piece;
                piece = zeros(0,4);
            end
            start = point;
            at = at+1;
            hasCut = true;
        end
        % The endpoint tolerance only applies to a cut on the final
        % segment itself. A loop may return to a much earlier cut.
        if seg == size(lines,1) && hasCut && norm(start-finish) <= 0.01
            continue
        end
        if any(start ~= finish)
            piece(end+1,:) = [start finish];
        end
    end
    if ~isempty(piece)
        newLD.contours{end+1} = piece;
    end
end
newLD.numContours = numel(newLD.contours);
end
