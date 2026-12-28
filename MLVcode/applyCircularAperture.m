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

center = double(vecLD.imsize(:).') / 2;
if nargin < 2
    radius = min(center);
end

% prep the new data structure
maskedLD.originalImage = vecLD.originalImage;
maskedLD.imsize = vecLD.imsize;
maskedLD.lineMethod = vecLD.lineMethod;
maskedLD.numContours = 0;
maskedLD.contours = {};

validateattributes(radius,{'numeric'},{'scalar','real','finite','nonnegative'});
r2 = double(radius)^2;
if r2 == 0
    return;
end
boundaryTol = 8*eps(r2);
for c = 1:vecLD.numContours
    segments = double(vecLD.contours{c});
    current = zeros(0,4);
    for s = 1:size(segments,1)
        a = segments(s,1:2);
        b = segments(s,3:4);
        d = b-a;
        dd = d(1)^2 + d(2)^2;
        if dd == 0
            continue;
        end
        p = a-center;
        q = b-center;
        da = p(1)^2 + p(2)^2 - r2;
        db = q(1)^2 + q(2)^2 - r2;
        outsideA = da > boundaryTol;
        outsideB = db > boundaryTol;
        % Only join at an original, visible vertex. Check before skipping
        % invisible segments, which may lead back to the same boundary.
        if ~isempty(current) && (outsideA || ~isequal(current(end,3:4),a))
            maskedLD.contours{end+1} = current;
            current = zeros(0,4);
        end
        if outsideA || outsideB
            % An endpoint on the circle facing out has no visible length.
            if (da >= -boundaryTol && p(1)*d(1)+p(2)*d(2) >= 0) || ...
               (db >= -boundaryTol && q(1)*d(1)+q(2)*d(2) <= 0)
                continue;
            end
            % Use the unnormalized line to avoid manufacturing a short
            % chord when a tangent's unit vector rounds toward the center.
            cross = p(1)*d(2)-p(2)*d(1);
            disc = r2*dd - cross^2;
            if disc <= 8*eps(r2*dd)
                continue;
            end
            foot = center + (cross/dd)*[d(2) -d(1)];
            half = (sqrt(disc)/dd)*d;
            if outsideA
                a = foot-half;
            end
            if outsideB
                b = foot+half;
            end
        end
        current(end+1,:) = [a,b];
        if outsideB
            maskedLD.contours{end+1} = current;
            current = zeros(0,4);
        end
    end
    if ~isempty(current)
        maskedLD.contours{end+1} = current;
    end
end
maskedLD.numContours = numel(maskedLD.contours);
