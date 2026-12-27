function [vecLD,lengthHistogram,bins,shortName] = getLengthStats(vecLD,numBins,minmaxLength)
% [vecLD,lengthHistogram,bins] = getLengthStats(vecLD,numBins,minmaxLength)
%       computes the length histogram with logarithmically scaled bins, weighted by contour length
%
% Input: 
%   vecLD - vectorized line drawing
%   numBins - number of histogram bins; default: 8
%   minmaxLength - the minimum and maximum length: used as the lower bound of the histogram
%               (default: [2,sum(vecLD.imsize)])
%
% Output:
%   vecLD: the line drawing structure with length histogram added
%   lengthHistogram: the histogram of lengths of contours,
%                    weighted by their lengths
%   bins: a vector with the bin centers
%   shortName: 'len'

% -----------------------------------------------------
% This file is part of the Mid Level Vision Toolbox: 
% http://www.mlvtoolbox.org
%
% Copyright Dirk Bernhardt-Walther
% University of Toronto, Toronto, Ontario, Canada, 2022
%
% Contact: dirk.walther@gmail.com
%------------------------------------------------------

if ~isfield(vecLD, 'lengths') || ~isfield(vecLD, 'contourLengths')
    vecLD = computeLength(vecLD);
end

if nargin < 3
    minmaxLength = [2,sum(vecLD.imsize)];
end
if nargin < 2
    numBins = 8;
end
validateattributes(numBins,{'numeric'},{'scalar','real','finite','integer','positive'});
numBins = double(numBins);

[binBoundary,bins] = logHistogramBins(minmaxLength,numBins);
logLengths = log10(vecLD.contourLengths + 1);
vecLD.lengthHistograms = NaN(vecLD.numContours,numBins);

for c = 1:vecLD.numContours
    thisHist = zeros(1,numBins);
    for b = 1:numBins
        if logLengths(c) < binBoundary(b+1) || (b == numBins)
            thisHist(b) = thisHist(b) + vecLD.contourLengths(c);
            break
        end
    end
    vecLD.lengthHistograms(c,:) = thisHist;
end

vecLD.normLengthHistograms = normalizeByContourLength(vecLD.lengthHistograms,vecLD.contourLengths);
vecLD.sumLengthHistogram = sum(vecLD.lengthHistograms,1);
vecLD.normSumLengthHistogram = normalizeByContourLength(vecLD.sumLengthHistogram,sum(vecLD.contourLengths));
lengthHistogram = vecLD.sumLengthHistogram;
vecLD.lengthBins = bins;
shortName = 'len';
