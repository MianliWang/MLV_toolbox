function [vecLD,curvatureHistogram,bins,shortName] = getCurvatureStats(vecLD,numBins,minmaxCurvature)
% [vecLD,curvatureHistogram,bins] = getCurvatureStats(vecLD,numBins,minmaxCurvature)
%       computes the curvature histogram with logarithmically scaled bins, weighted by segment length
%
% Input: 
%   vecLD - vectorized line drawing
%   numBins - number of histogram bins; default: 8
%   minmaxCurvature - the minimum and maximum curvature: used as the lower bound of the histogram
%                  (default: [0,90])
%
% Output:
%   vecLD: the line drawing structure with curvature histogram added for
%   each contour
%   curvatureHistogram: the histogram of curvature of line segments, 
%                    weighted by their lengths
%   bins: a vector with the bin centers
%   shortName: 'curv'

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
if ~isfield(vecLD, 'curvatures')
    vecLD = computeCurvature(vecLD);
end
if nargin < 3
    minmaxCurvature = [0,90];
end
if nargin < 2
    numBins = 8;
end
validateattributes(numBins,{'numeric'},{'scalar','real','finite','integer','positive'});
numBins = double(numBins);

[binBoundary,bins] = logHistogramBins(minmaxCurvature,numBins);

vecLD.curvatureHistograms = zeros(vecLD.numContours,numBins);
for c = 1:vecLD.numContours
    logCurvatures = log10(vecLD.curvatures{c}+1);
    for s = 1:numel(logCurvatures)
        for b = 1:numBins
            if logCurvatures(s) < binBoundary(b+1) || (b == numBins)
                vecLD.curvatureHistograms(c,b) = vecLD.curvatureHistograms(c,b) + vecLD.lengths{c}(s);
                break;
            end
        end
    end
end

vecLD.normCurvatureHistograms = normalizeByContourLength(vecLD.curvatureHistograms,vecLD.contourLengths);
vecLD.sumCurvatureHistogram = sum(vecLD.curvatureHistograms,1);
vecLD.normSumCurvatureHistogram = normalizeByContourLength(vecLD.sumCurvatureHistogram,sum(vecLD.contourLengths));
curvatureHistogram = vecLD.sumCurvatureHistogram;
vecLD.curvatureBins = bins;
shortName = 'curv';
