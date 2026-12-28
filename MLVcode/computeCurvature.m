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
        % Below 1/65536 pixel the divisor amplifies angle roundoff by
        % more than 65536. Preserve each positive length and its turn.
        short = lengths(valid) < 2^-16;
        short(end-1) = short(end-1) || short(end);
        for k = find(short(1:end-1))
            pair = double(vecLD.contours{c}(valid(k:k+1),:));
            delta(k) = shortStepTurn(pair(:,3:4)-pair(:,1:2));
        end
        % The last non-degenerate segment uses the preceding turn.
        values(valid) = [delta,delta(end)] ./ lengths(valid);
    end
    vecLD.curvatures{c} = values;
end
end

function angle = shortStepTurn(uv)
% Use determinant and dot product instead of subtracting rounded directions.
% Scale each vector by a power of two to keep products in range.
[~,exponent] = log2(max(abs(uv),[],2));
uv = pow2(uv,-exponent(:,[1 1]));
crossTerms = uv(1,:).*uv(2,[2 1]);
cross = abs(crossTerms(1)-crossTerms(2));
dot = sum(uv(1,:).*uv(2,:));
% Evaluate atan2(cross,dot) in the same order as computeCurvature.py.
% Four half-angle reductions give x <= tan(pi/64) < 0.05. The first
% omitted term bounds the atan series error by x^15 / 15.
if cross == abs(dot)
    angle = 45;
else
    x = min(cross,abs(dot))/max(cross,abs(dot));
    for k = 1:4
        x = x/(1+sqrt(1+x*x));
    end
    term = x;
    total = x;
    factor = -x*x;
    for n = 3:2:13
        term = term*factor;
        total = total+term/n;
    end
    angle = total*(16*180/pi);
    if cross > abs(dot), angle = 90-angle; end
end
if dot < 0, angle = 180-angle; end
end
