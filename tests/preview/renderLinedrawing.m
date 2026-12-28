function img = renderLinedrawing(vecLD,img,imsize,lineWidth,color,mode)
% img = renderLinedrawing(vecLD,img,imSize,lineWidth,color,mode)
%   Draws the vectorized line drawing into an image.
%
% Input:
%   vecLD - the vectorized line drawing to be drawn.
%   img - an existing image to draw into. If [], a new RGB image with a white background 
%         will be initialized. Default: []
%   imsize - the image size in [w,h]. If imsize is different from vecLD.imsize, the
%            drawing will be scaled up or down to the new imsize.
%            default: [] (use vecLD.imsize)
%   linewidth - the width of the contour lines in pixels.
%               default: 1
%   color - the RGB color for drawing the contours.
%           default: [0,0,0] (black)
%   mode - 'native' uses insertShape (default). 'portable' draws one-pixel
%          lines from one-based coordinates using the same rule as pyMLV.
%
% Return:
%   img - the RGB image with the contours drawn in.

% -----------------------------------------------------
% This file is part of the Mid Level Vision Toolbox: 
% http://www.mlvtoolbox.org
%
% Copyright Dirk Bernhardt-Walther
% University of Toronto, Toronto, Ontario, Canada, 2022
%
% Contact: dirk.walther@gmail.com
%------------------------------------------------------


if nargin < 6
    mode = 'native';
end
if nargin < 5
    color = [0,0,0];
end

if nargin < 4
    lineWidth = 1;
end

if nargin < 3
    imsize = [];
end
if isempty(imsize)
    imsize = vecLD.imsize;
end

if nargin < 2
    img = [];
end
if strcmp(mode,'portable')
    source = double(vecLD.imsize(:)');
    validateattributes(source,{'double'},{'numel',2,'positive','finite','real'});
    target = double(imsize(:)');
    validateattributes(target,{'double'},{'numel',2,'positive','finite','real'});
    target = floor(target) + (target-floor(target) >= 0.5);
    if any(target < 1)
        error('renderLinedrawing:Size','Each dimension must round to at least one pixel.');
    end
    if ~isequal(lineWidth,1)
        error('renderLinedrawing:Width','Portable lines must be one pixel wide.');
    end
    validateattributes(color,{'numeric'},{'numel',3,'real','finite'});
    if isempty(img)
        img = ones(target(2),target(1),3);
    elseif ~isequal(size(img),[target(2) target(1) 3])
        error('renderLinedrawing:Size','Expected an RGB image matching imsize.');
    end
    for c = 1:vecLD.numContours
        idx = portableLineIndices(vecLD.contours{c},source,target);
        for channel = 1:3
            img(idx + (channel-1)*prod(target)) = color(channel);
        end
    end
    return
elseif ~strcmp(mode,'native')
    error('renderLinedrawing:Mode','Expected native or portable mode.');
end
if isempty(img)
    imsize = round(imsize);
    img = ones([imsize(2), imsize(1), 3]);
end

% define a vector for scaling the coordinates up or down as needed
scaleVec = imsize ./ vecLD.imsize;
scaleVec = [scaleVec,scaleVec];

% loop over contours
for c = 1:vecLD.numContours
    scaledCoords = vecLD.contours{c} .* repmat(scaleVec,size(vecLD.contours{c},1),1);
    img = insertShape(img,'Line',scaledCoords,'Color',color,'LineWidth',lineWidth,'Opacity',1,'SmoothEdges',false);
end

% That's it, we're done.

