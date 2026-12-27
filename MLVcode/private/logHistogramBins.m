function [edges,centers] = logHistogramBins(bounds,numBins)
% Use the same log10(1+x) scale for length and curvature. Coincident bounds
% occur for a constant range (e.g. a 1x1 drawing). Then all centers coincide
% and values at the boundary fall in the final, closed bin as usual.
validateattributes(bounds,{'numeric'},{'vector','numel',2,'real','finite','nonnegative'});
validateattributes(bounds(:),{'numeric'},{'nondecreasing'});
limits = log10(double(bounds) + 1);
step = (limits(2)-limits(1))/numBins;
if step == 0
    edges = repmat(limits(1),1,numBins+1);
    centers = repmat(double(bounds(1)),1,numBins);
else
    edges = limits(1):step:limits(2);
    centers = 10.^(edges(2:end) - step/2) - 1;
end
end
