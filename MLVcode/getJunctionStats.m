function [vecLD,histograms,bins,shortNames] = getJunctionStats(vecLD,numAngleBins,junctionTypes)
% vecLD = getJunctionStats(vecLD,numAngleBins,junctionTypes)
%       computes the histograms for junction types and junction angles.
%
% Input:
%   vecLD - vectorized line drawing
%   numAngleBins - the number of bins for the junction angle histogram
%                  default: 8
%   junctionTypes - which types to include in the type histogram
%                   default: {'T','Y','X','Arrow','Star'}
%
% Return:
%   vecLD: vectorized line drawing with the junction histograms added
%   histograms: counts by type and by minimum angle (all junctions).
%               Both rows are zero-filled when there are no junctions.
%   bins: cell array containing type names and angle bin centers
%   shortNames: {'juncType','juncAngle'}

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
    junctionTypes = {'T','Y','X','Arrow','Star'};
end

if nargin < 2
    numAngleBins = 8;
end
validateattributes(numAngleBins,{'numeric'},{'scalar','real','finite','integer','positive'});
numAngleBins = double(numAngleBins);
if ischar(junctionTypes) || isstring(junctionTypes)
    junctionTypes = cellstr(junctionTypes);
end

if ~isfield(vecLD,'junctions')
    vecLD = computeJunctions(vecLD);
end

% Keep one column per requested bin even for drawings without junctions.
if isempty(vecLD.junctions)
    vecLD.junctionContourHistograms = zeros(vecLD.numContours,numel(junctionTypes));
    vecLD.normJunctionContourHistograms = vecLD.junctionContourHistograms;
    vecLD.junctionTypeHistogram = zeros(1,numel(junctionTypes));
    vecLD.normJunctionTypeHistogram = vecLD.junctionTypeHistogram;
else
    if ~isfield(vecLD,'contourLengths')
        vecLD = computeLength(vecLD);
    end

    % junction types
    theseTypes = {vecLD.junctions(:).type};
    typeHist = zeros(1,numel(junctionTypes));
    
    % prepare the counts of junctions that each contour participates in
    vecLD.junctionContourHistograms = zeros(vecLD.numContours,numel(junctionTypes));
    
    % count it all up
    for t = 1:numel(junctionTypes)
        thisJ = strcmp(junctionTypes{t},theseTypes);
        typeHist(t) = sum(thisJ);
        contours = [vecLD.junctions(thisJ).contourIDs];
        for c = unique(contours)
            vecLD.junctionContourHistograms(c,t) = sum(contours == c);
        end
    end
    vecLD.normJunctionContourHistograms = normalizeByContourLength(vecLD.junctionContourHistograms,vecLD.contourLengths);
    vecLD.junctionTypeHistogram = typeHist;
    vecLD.normJunctionTypeHistogram = normalizeByContourLength(typeHist,sum(vecLD.contourLengths));
end
vecLD.junctionTypeBins = junctionTypes;

% junctionAngles
maxAngle = 120;
binStep = maxAngle/numAngleBins;
angleBins = [binStep/2:binStep:maxAngle-binStep/2];
if isempty(vecLD.junctions)
    vecLD.junctionAngleHistogram = zeros(1,numAngleBins);
    vecLD.normJunctionAngleHistogram = vecLD.junctionAngleHistogram;
else
    angles = [vecLD.junctions(:).minAngle];
    % hist interprets a scalar second argument as a bin count, not a center.
    if numAngleBins == 1
        angleHist = nnz(~isnan(angles));
    else
        % Within 1e-12 degrees of a midpoint, use hist's lower bin.
        % This covers roundoff from coordinates and both ray directions.
        % Apply the tolerance only to binning, never to the measured rays.
        tieTolerance = 1e-12;
        angleHist = hist(double(angles)-tieTolerance,angleBins);
    end
    vecLD.junctionAngleHistogram = angleHist;
    vecLD.normJunctionAngleHistogram = normalizeByContourLength(angleHist,sum(vecLD.contourLengths));
end
vecLD.junctionAngleBins = angleBins;

histograms = {vecLD.junctionTypeHistogram,vecLD.junctionAngleHistogram};
bins = {junctionTypes,angleBins};
shortNames = {'juncType','juncAngle'};
