function [vecLD,histogram,bins,shortName] = getMATpropertyStats(vecLD,property,numBins)
% vecLD = getMATpropertyStats(vecLD,property)
%   Computes the histogram for a MAT property.
%
% Input:
%   vecLD - the vectorized line drawing structure with the MAT property
%           already computed
%   property - the name of the property, used to read the property from vecLD
%   numBins - the number of bins for the histogram - default: 8
%
% Output:
%   vecLD: the line drawing structure with property histogram added for each contour
%   histogram: the summary histogram of property for the entire drawing
%   bins: a vector with the bin centers
%   shortName: a shortened name of property (first 3 letters)
%
% See also: computeMATproperty, computeAllMATproperties

% -----------------------------------------------------
% This file is part of the Mid Level Vision Toolbox: 
% http://www.mlvtoolbox.org
%
% Copyright Dirk Bernhardt-Walther
% University of Toronto, Toronto, Ontario, Canada, 2022
%
% Contact: dirk.walther@gmail.com
%------------------------------------------------------

if nargin < 3
    numBins = 8;
end
validateattributes(numBins,{'numeric'},{'scalar','real','finite','integer','positive'});
numBins = double(numBins);
property = char(property);
if ~isfield(vecLD,'contourLengths')
    vecLD = computeLength(vecLD);
end

binWidth = 1/numBins;
bins = [binWidth:binWidth:1] - binWidth/2;
vecLD.([property,'Bins']) = bins;
vecLD.([property,'Histograms']) = zeros(vecLD.numContours,numBins);

for c = 1:vecLD.numContours
    thisProp = vecLD.(property){c};
    thisProp = thisProp(isfinite(thisProp));
    if isempty(thisProp)
        continue;
    elseif numBins == 1
        % With only one center, hist would interpret it as a bin count.
        vecLD.([property,'Histograms'])(c,:) = numel(thisProp);
    else
        vecLD.([property,'Histograms'])(c,:) = hist(thisProp,bins);
    end
end

vecLD.([property,'NormHistograms']) = normalizeByContourLength(vecLD.([property,'Histograms']),vecLD.contourLengths);
histogram = sum(vecLD.([property,'Histograms']),1);
vecLD.([property,'SumHistogram']) = histogram;
vecLD.([property,'NormSumHistogram']) = normalizeByContourLength(histogram,sum(vecLD.contourLengths));

shortName = property(1:min(3,end));
