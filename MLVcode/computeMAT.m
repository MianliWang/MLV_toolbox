function MAT = computeMAT(imgLD,threshold_angle,mode)
% MAT = computeMAT(imgLD, threshold_angle, mode)
%   Extracts the Medial Axis Transform from a given line drawing image (imgLD) and 
%   returns its distance map, its average out flux (AOF) map and the skeleton.
% 
% Input: 
%   imgLD - a line drawing image
%   threshold_angle - threshold on the object angle
%                    default: [] selects a flux threshold of 0.3
%   mode - 'native' (default) or 'portable' for base MATLAB extraction
%
% Output:
%   MAT - a matlab struct with the following fields:
%       skeleton - a binary image the same size as imgLD. 1s
%                  represent where skeleton appears
%       distance_map - a distance transformed image as the same size as imgLD
%       AOF - average outward flux image computed from the distance transform 

% -----------------------------------------------------
% This file is part of the Mid Level Vision Toolbox: 
% http://www.mlvtoolbox.org
%
% Copyright Morteza Rezanejad
% University of Toronto, Toronto, Ontario, Canada, 2022
%
% Contact: Morteza.Rezanejad@gmail.com
%------------------------------------------------------

binaryImage = imgLD;
if nargin < 3, mode = 'native'; end


% aof = 2/pi * sin(Object_Angle)
if nargin < 2 || isempty(threshold_angle)
    % 28 degrees 
    threshold = 0.3; 
else
    threshold = 2/pi*sind(threshold_angle);
end

% in case the input image has three channels
if strcmp(mode,'portable') && ndims(binaryImage) == 3 && ismember(size(binaryImage,3),[3 4])
    binaryImage = any(binaryImage(:,:,1:3) ~= 0,3);
elseif ndims(binaryImage) == 3
    binaryImage = rgb2gray(binaryImage);
end

[fluxImage,skeletonImage,distImage,~]=extract2DSkeletonFromBinaryImage(binaryImage,threshold,mode);

% skeleton
MAT.skeleton = skeletonImage;

% distance map
MAT.distance_map = distImage;

% average outward flux map
MAT.AOF = fluxImage;

end
