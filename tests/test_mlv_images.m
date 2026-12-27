function test_mlv_images()
% Exercise a real edge-map import without either learned RGB model.
img = uint8(255*ones(36,64));
img(6,6:24) = 0;
img(25,28:58) = 0;
file = [tempname '.png'];
restore = onCleanup(@()delete(file)); %#ok<NASGU>
imwrite(img,file);
d = traceLinedrawingFromEdgeMap(file);
d = computeLength(d);
assert(isequal(d.imsize,[64 36]) && d.numContours==2);
assert(isequal(sort(d.contourLengths),[18;30]));
dup = d;
dup.contours = {d.contours{1},d.contours{1},d.contours{2}};
dup.numContours = 3;
dup = computeLength(mergeLineSegments(dup,1));
assert(isequal(sort(dup.contourLengths),[18;30]));
labels = zeros(8,10);
labels(:,6:end) = 1;
mask = labelMatrix2edges(labels);
assert(all(all(mask(:,5:6))) && ~any(any(mask(2:7,[2:4 7:9]))));

d.imsize = [33 25];
d.numContours = 1;
d.contours = {[6 5 25 5;25 5 25 20;25 20 6 20;6 20 6 5]};
d = computeContourProperties(d);
density = generateFeatureDensityMap(d,'orientation');
assert(density(5,12)==0 && density(11,25)==90);
density = generateFeatureDensityMap(d,'curvature');
assert(abs(density(5,12)-90/19)<1e-9 && abs(density(11,25)-6)<1e-9);
density = generateFeatureDensityMap(d,'length');
assert(density(5,12)==68 && density(11,25)==68);
density = generateFeatureDensityMap(d,'junctions');
assert(~any(density(:)));
for property = {'length','orientation','curvature'}
    [indices,cmap] = computeColorIndex(d,property{1});
    assert(all(indices{1}>=1 & indices{1}<=size(cmap,1)));
end
for k = 0:2
    [~,~,scores] = fitLineSegments(zeros(k,2));
    assert(isequal(size(scores),[k,1]) && all(isfinite(scores)));
end
branch.X = (1:13)';
branch.Y = 5*ones(13,1);
branch.Radius = 4*ones(13,1);
result = computeMATpropertyPerBranch(branch,'parallelism');
assert(abs(result(7)-1)<1e-10);
result = computeMATpropertyPerBranch(branch,'separation');
assert(max(abs(result-.75^10))<1e-10);
if ~exist('OCTAVE_VERSION','builtin')
    result = computeMATpropertyPerBranch(branch,'taper');
    assert(abs(result(7)-1)<1e-10);
end

% A small exact rectangle and its transposed batch shape. No stored MAT.
img = true(25,33);
img([5 20],6:25) = false;
img(5:20,[6 25]) = false;
rgb = renderLinedrawing(d);
assert(isequal(logical(rgb(:,:,1)),img));
[drawings,transforms,ratings] = computeAllMATfromVecLD([d;d]);
assert(isequal(size(drawings),[2 1]) && isequal(size(transforms),[2 1]));
assert(isequal(size(ratings),[2 1]));
assert(isequaln(drawings(1),drawings(2)) && isequaln(ratings(1),ratings(2)));
M = transforms(1);
assert(isequal(size(M.skeleton),size(img)) && any(M.skeleton(:)));
assert(all(isfinite(M.AOF(:))) && all(isfinite(M.distance_map(:))));
assert(M.distance_map(5,12)==0 && M.distance_map(11,12)>0);
for name = {'parallelism','separation','mirror'}
    x = ratings(1).(name{1});
    assert(all(isfinite(x(:))) && all(x(:)>=0 & x(:)<=1) && any(x(:)>0));
    samples = drawings(1).([name{1} '_allScores']);
    h = drawings(1).([name{1} 'SumHistogram']);
    assert(~isempty(samples) && sum(h)==numel(samples));
end
end
