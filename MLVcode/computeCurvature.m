function vecLD = computeCurvature(vecLD)
% vecLD = computeCurvature(vecLD)
%         computes curvature for the contours in the vectorized line
%         drawing vecLD
% Input:
%   vecLD - vectorized line drawing data structure
% Output:
%   vecLD- a vector LD of structs with curvature information added

% -----------------------------------------------------
% This file is part of the Mid Level Vision Toolbox: 
% http://www.mlvtoolbox.org
%
% Copyright Dirk Bernhardt-Walther
% University of Toronto, Toronto, Ontario, Canada, 2022
%
% Contact: dirk.walther@gmail.com
%------------------------------------------------------

if ~isfield(vecLD,'orientations')
    vecLD = computeOrientation(vecLD);
end

if ~isfield(vecLD,'lengths')
    vecLD = computeLength(vecLD);
end

vecLD.curvatures = {};
for c = 1:vecLD.numContours
    % Repeated vertices have no direction. Keep their segment indices,
    % but skip zero-length steps when choosing either neighbour.
    lengths = vecLD.lengths{c}(:)';
    valid = find(lengths > 0);
    values = zeros(size(lengths));
    if numel(valid) > 1
        angles = vecLD.orientations{c}(:)';
        delta = abs(diff(angles(valid)));
        delta = min(delta,360-delta);
        % The last non-degenerate segment uses the preceding turn.
        values(valid) = [delta,delta(end)] ./ lengths(valid);
    end
    vecLD.curvatures{c} = values;
end
