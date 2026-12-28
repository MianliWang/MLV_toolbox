function test_portable_raster()
% Exercise the shared rasterizer without requiring insertShape.
d.imsize = [10 9];
d.numContours = 1;
d.contours = {uint16([1 1 4 1; 7 9 10 9])};
img = renderLinedrawing(d,[],[],1,[0 0 0],'portable');
expected = ones(9,10,3);
expected(1,1:4,:) = 0;
expected(9,7:10,:) = 0;
assert(isequal(img,expected));

d.contours = {[1 1 9 1]};
img = renderLinedrawing(d,[],[4.5 4.5],1,[0 0 0],'portable');
assert(isequal(img(:,:,1),[zeros(1,5); ones(4,5)]));

d.contours = {[-20 9 20 9; 11 1 11 9; 1 0 1 10]};
img = renderLinedrawing(d,[],[],1,[0 0 0],'portable');
assert(~any(img(9,:,1)) && ~any(img(:,1,1)) && all(all(img(1:8,2:end,1))));

% MATLAB R2025b insertShape ignores a zero-length stroke but draws a
% nonzero segment clipped down to a single visible pixel.
d.contours = {[2 2 2 2; 0 2 1 3; 2.5 2.5 6.5 4.5]};
img = renderLinedrawing(d,[],[],1,[0 0 0],'portable');
assert(isequal(find(~img(:,:,1))',[3 21 31 40 50 59]));

% A corner crossing can miss the second edge if clipping bends the ray.
d.contours = {[-21 10 21 -8; 7 3 -2 10; 12 12 8.5 -2.5]};
img = renderLinedrawing(d,[],[],1,[0 0 0],'portable');
assert(isequal(find(~img(:,:,1))',[1 8 16 24 32 41 49 57 82 83]));

d.contours = {[1 1 8 6; 8 6 8 1; 1 1 8 6]};
img = renderLinedrawing(d,[],[],1,[0 0 0],'portable');
values = reshape(1:90,9,10);
values(1,1) = 0;
values(1,8) = NaN;
out = MATpropertiesToContours(d,values,'mirror','portable');
ink = img(:,:,1)==0;
[y,x] = find(ink & isfinite(values) & values~=0);
assert(isequal(out.mirror_allX,x') && isequal(out.mirror_allY,y'));
assert(isequal(out.mirror_allScores,values(sub2ind(size(values),y,x))'));
assert(numel(out.mirror{1})==nnz(ink) && nnz(isnan(out.mirror{1}))==2);
end
