function [topLD,bottomLD] = splitRankedContours(vecLD,order,fraction)
% Apply the same whole-contour length budget from each end of the ranking.
validateattributes(fraction,{'numeric'},{'scalar','real','finite','>=',0,'<=',1});
order = order(:);
lengths = vecLD.contourLengths(order);
budget = fraction * sum(lengths);
if fraction == 1
    top = order;
    bottom = order;
else
    bottom = order(cumsum(lengths) <= budget);
    % Preserve the original ascending order in both results.
    top = order(flipud(cumsum(flipud(lengths(:)))) <= budget);
end
topLD = subset(vecLD,top,'top',fraction);
bottomLD = subset(vecLD,bottom,'bottom',fraction);
end

function result = subset(vecLD,idx,side,fraction)
result.originalImage = vecLD.originalImage;
result.imsize = vecLD.imsize;
result.lineMethod = sprintf('%s - split %s %g',vecLD.lineMethod,side,fraction);
result.numContours = numel(idx);
result.contours = vecLD.contours(idx);
result = computeContourProperties(result);
end
