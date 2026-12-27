function [middleLD, junctionLD] = splitLDmiddleSegmentsVsJunctions(vecLD)
% [middleLD, junctionLD] = splitLDmiddleSegmentsVsJunctions(vecLD)
% Divides the contours into middle segments between junctions and the end
% quarters of the segments around junctions.
%
% Input:
%   vecLD - the vectorized line drawing to be split
% 
% Output:
%   middleLD - vectorized line drawing with the middle segments
%   junctionLD - vectorized line drawing with segments at the junctions

% This functionality was used in:
% John Wilder, Sven Dickinson, Allan Jepson, Dirk B. Walther
% Spatial relationships between contours impact rapid scene classification. 
% Journal of Vision 2018;18(8):1. doi: https://doi.org/10.1167/18.8.1.

% -----------------------------------------------------
% This file is part of the Mid Level Vision Toolbox: 
% http://www.mlvtoolbox.org
%
% Copyright Dirk Bernhardt-Walther
% University of Toronto, Toronto, Ontario, Canada, 2022
%
% Contact: dirk.walther@gmail.com
%------------------------------------------------------

% first, segment the LD at the junctions
vecLD = segmentContoursAtJunctions(vecLD);

% compute lengths for dividing the contours
vecLD = computeLength(vecLD);

% set up the new data structures
middleLD.originalImage = vecLD.originalImage;
middleLD.imsize = vecLD.imsize;
middleLD.lineMethod = vecLD.lineMethod;
middleLD.numContours = 0;
middleLD.contours = {};
junctionLD = middleLD;

% loop over the contours and split them up
for c = 1:vecLD.numContours

    % skip contours with zero length
    if vecLD.contourLengths(c) == 0
        continue;
    end

    % Intersect each segment's arc-length interval with each quarter
    % range. A cut may coincide with a vertex or both cuts may land on
    % the same segment.
    lengths = vecLD.lengths{c};
    ends = cumsum(lengths);
    starts = [0;ends(1:end-1)];
    limits = ends(end) * [0 0.25 0.75 1];
    for part = 1:3
        take = ends > limits(part) & starts < limits(part+1) & lengths > 0;
        lines = double(vecLD.contours{c}(take,:));
        v = lines(:,3:4) - lines(:,1:2);
        first = max(0,limits(part)-starts(take)) ./ lengths(take);
        last = max(0,ends(take)-limits(part+1)) ./ lengths(take);
        piece = [lines(:,1:2)+first.*v,lines(:,3:4)-last.*v];
        if part == 2
            middleLD.contours{end+1} = piece;
        else
            junctionLD.contours{end+1} = piece;
        end
    end
end
junctionLD.numContours = numel(junctionLD.contours);
middleLD.numContours = numel(middleLD.contours);
