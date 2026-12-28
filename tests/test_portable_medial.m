function test_portable_medial()
% Check one-based rendering and the medial axis with base MATLAB.
d.imsize = [48 25];
d.numContours = 2;
d.contours = {[4 7 45 7],[4 19 45 19]};
rgb = renderLinedrawing(d,[],[],1,[0 0 0],'portable');
mat = computeMAT(rgb,[],'portable');
assert(isa(mat.distance_map,'single') && islogical(mat.skeleton));
assert(all(mat.skeleton(13,9:40)) && all(mat.distance_map(13,9:40)==6));
assert(all(isfinite(mat.AOF(:))));
[f,s,dist,b] = extract2DSkeletonFromBinaryImage(rgb(:,:,1),0.3,'portable');
assert(isequal(f,mat.AOF) && isequal(s,mat.skeleton));
assert(isequal(dist,mat.distance_map) && isequal(b,rgb(:,:,1)));
[~,idx] = computeGradientVectorField(b,'portable');
assert(idx(13,20)==sub2ind(size(b),7,20));
assert(isequal(mat,computeMAT(uint8(255*rgb),[],'portable')));

blank = computeMAT(ones(13,19),[],'portable');
assert(~any(blank.skeleton(:)) && ~any(blank.AOF(:)));
assert(all(blank.distance_map(:)==Inf));
[~,~,~,b] = extract2DSkeletonFromBinaryImage(zeros(2),0.3,'portable');
assert(isequal(~b,logical(eye(2))));

% At each pixel the nearest target must be the first minimum in
% column-major order. An isolated zero has a negative distance.
a = true(6,9);
a(3,4) = false;
[D,I] = computeGradientVectorField(a,'portable');
assert(D(3,4)==-1 && I(3,4)==sub2ind(size(a),3,3));
assert(D(1,1)==single(sqrt(13)) && I(1,1)==sub2ind(size(a),3,4));
end
