function [vecLD,MAT,MATskel] = computeAllMATfromVecLD(vecLD,mode)
% [vecLD,MAT,MATskel] = computeAllMATfromVecLD(vecLD,mode)
%   Computes the medial axis properties for a line drawing structure.
%
% Input:
%   vecLD - the vectorized line drawing structure. This drawing will be
%   rendered into an image in order to compute the medial axis properties.
%   If vecLD is an entire vector of line drawings, the properties are
%   computed for each of them in turn.
%   mode - 'native' (default) or 'portable' for rendering, extraction and
%   projection. Computing branch properties still requires toolboxes.
%
% Output:
%   vecLD - the line drawing structure with the medial axis properties added.
%           If the input vecLD is a vector of line drawing structures, so
%           will be the result vecLD.
%   MAT - the medial axis
%         In case of multiple vecLD as input, this will be a vector of MATs.
%   MATskel - the MAT skelton image with ratings

% -----------------------------------------------------
% This file is part of the Mid Level Vision Toolbox: 
% http://www.mlvtoolbox.org
%
% Copyright Dirk Bernhardt-Walther
% University of Toronto, Toronto, Ontario, Canada, 2022
%
% Contact: dirk.walther@gmail.com
%------------------------------------------------------

% Deal with the case of a vector of vecLD structures
if nargin < 2, mode = 'native'; end
if isempty(vecLD)
    MAT = repmat(struct(),size(vecLD));
    MATskel = MAT;
    return;
end
if numel(vecLD) > 1
    drawings = cell(size(vecLD));
    transforms = cell(size(vecLD));
    ratings = cell(size(vecLD));
    for l = 1:numel(vecLD)
        fprintf('Processing %s (%d of %d)...\n',vecLD(l).originalImage,l,numel(vecLD));
        [drawings{l},transforms{l},ratings{l}] = computeAllMATfromVecLD(vecLD(l),mode);
    end
    MAT = reshape([transforms{:}],size(vecLD));
    MATskel = reshape([ratings{:}],size(vecLD));
    vecLD = reshape([drawings{:}],size(vecLD));
    fprintf('Done.\n');
    return;
end

% This is the actual process for a single vecLD
img = renderLinedrawing(vecLD,[],[],1,[0 0 0],mode);
MAT = computeMAT(img,[],mode);
[MATimg,MATskel] = computeAllMATproperties(MAT,img);
properties = fieldnames(MATimg);

for p = 1:length(properties)
    thisPropImg = MATimg.(properties{p});
    vecLD = MATpropertiesToContours(vecLD,thisPropImg,properties{p},mode);
    vecLD = getMATpropertyStats(vecLD,properties{p});
end
