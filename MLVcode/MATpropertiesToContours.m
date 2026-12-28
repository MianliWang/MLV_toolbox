function vecLD = MATpropertiesToContours(vecLD,MATpropertyImage,property,mode)
% vecLD = MATpropertiesToContours(vecLD,MATpropertyImage,property,mode)
%   Maps the MAT properties from the MATpropertyImage back onto the
%   contours given by vecLD and stores the results for each contour in the
%   vecLD data structure.
%
% Input:
%   vecLD - the vectorized line drawings data structure
%   MATpropertyImage - image with the MAT properties as obtained from mapMATtoContour
%   property - string with the name of the property. This string will be
%              used to name the field inside the vecLD data structure.
%   mode - 'native' (default) or 'portable', as used for renderLinedrawing.
%
% See also: mapMATtoContour

% -----------------------------------------------------
% This file is part of the Mid Level Vision Toolbox: 
% http://www.mlvtoolbox.org
%
% Copyright Dirk Bernhardt-Walther
% University of Toronto, Toronto, Ontario, Canada, 2022
%
% Contact: dirk.walther@gmail.com
%------------------------------------------------------


if nargin < 4
    mode = 'native';
end
portable = strcmp(mode,'portable');
if ~portable && ~strcmp(mode,'native')
    error('MATpropertiesToContours:Mode','Expected native or portable mode.');
end

% define a vector for scaling the coordinates up or down as needed
% MATpropertyImage = MATpropertyImage';
imsize = size(MATpropertyImage);
scaleVec = imsize([2,1]) ./ double(vecLD.imsize(:)');
scaleVec = [scaleVec,scaleVec];

vecLD.(property) = cell(1,vecLD.numContours);

allMeans = NaN(1,vecLD.numContours);

% collect all scores for the entier image
allInd = [];
allProp = [];

for c = 1:vecLD.numContours
    if portable
        thisInd = unique(portableLineIndices(vecLD.contours{c},vecLD.imsize,imsize([2 1])));
    else
        img = zeros(imsize);
        scaledCoords = vecLD.contours{c} .* repmat(scaleVec,size(vecLD.contours{c},1),1);
        img = insertShape(img,'Line',scaledCoords,'Color','w','LineWidth',1,'SmoothEdges',false);
        thisInd = find(img(:,:,1) > 0);
    end
    thisProp = reshape(MATpropertyImage(thisInd),1,[]);
    validProp = (thisProp~=0);
    if portable
        validProp = validProp & isfinite(thisProp);
    end
    allMeans(c) = mean(thisProp(validProp));
    thisProp(~validProp) = NaN;
    vecLD.(property){c} = thisProp;

    allInd = [allInd,thisInd(validProp)'];
    allProp = [allProp,thisProp(validProp)];
end

vecLD.([property,'Means']) = allMeans;
[Y,X] = ind2sub(imsize,allInd);
vecLD.([property,'_allX']) = X;
vecLD.([property,'_allY']) = Y;
vecLD.([property,'_allScores']) = allProp;

end
