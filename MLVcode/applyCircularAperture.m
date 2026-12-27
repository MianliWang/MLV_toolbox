function maskedLD = applyCircularAperture(vecLD,radius)
% maskedLD = applyCircularAperture(vecLD,radius)
%   Clips the contours at a circular aperture, centered at the center.
%
% Input:
%   vecLD - vectorized line drawing
%   radius - the radius of the circular aperture
%            default: min(vecLD.imsize) / 2

% References:
% This procedure was used for:
%
% Choo, H., & Walther, D. B. (2016). Contour junctions underlie neural 
% representations of scene categories in high-level human visual cortex. 
% Neuroimage, 135, 32-44. https://doi.org/10.1016/j.neuroimage.2016.04.021
%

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
    radius = min(vecLD.imsize)/2;
end

% prep the new data structure
maskedLD.originalImage = vecLD.originalImage;
maskedLD.imsize = vecLD.imsize;
maskedLD.lineMethod = vecLD.lineMethod;
maskedLD.numContours = 0;
maskedLD.contours = {};

center = vecLD.imsize / 2;

validateattributes(radius,{'numeric'},{'scalar','real','finite','nonnegative'});
for c = 1:vecLD.numContours
    segments = double(vecLD.contours{c});
    current = zeros(0,4);
    for s = 1:size(segments,1)
        a = segments(s,1:2);
        b = segments(s,3:4);
        d = b-a;
        len = hypot(d(1),d(2));
        if len == 0
            continue;
        end
        % Distances along the line, measured from a. A visible chord
        % can have both original endpoints outside the disk.
        u = d / len;
        offset = center-a;
        along = dot(offset,u);
        across = abs(offset(1)*u(2)-offset(2)*u(1));
        if across >= radius
            continue; % a tangent has no positive-length segment
        end
        halfChord = sqrt((radius-across)*(radius+across));
        first = max(0,along-halfChord);
        last = min(len,along+halfChord);
        if last <= first
            continue;
        end
        % Preserve original vertices at joins, even on the boundary.
        if norm(a-center) > radius
            a = a + first*u;
        end
        if norm(b-center) > radius
            b = segments(s,1:2) + last*u;
        end
        if last-first <= 8*eps(max(1,len))
            continue;
        end
        if ~isempty(current) && ~isequal(current(end,3:4),a)
            maskedLD.contours{end+1} = current;
            current = zeros(0,4);
        end
        current(end+1,:) = [a,b];
    end
    if ~isempty(current)
        maskedLD.contours{end+1} = current;
    end
end
maskedLD.numContours = numel(maskedLD.contours);
