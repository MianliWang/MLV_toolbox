function failures = check_native_raster(strict)
% Compare portable strokes to MATLAB insertShape on a small, non-square grid.
% Requires Computer Vision Toolbox. Pass false for a diagnostic run.
if nargin<1, strict = true; end
saved = rng;
restore = onCleanup(@() rng(saved)); %#ok<NASGU>
rng(541,'twister');
d.imsize = [10 9];
d.numContours = 1;
% Include ties, fractional endpoints, crossings and multi-edge clips.
lines = [randi([1 9],250,4); randi([-2 12],250,4); ...
         randi([-50 50],250,4); randi([-8 26],250,4)/2];
failures = 0;
for k = 1:size(lines,1)
    d.contours = {lines(k,:)};
    a = renderLinedrawing(d);
    b = renderLinedrawing(d,[],[],1,[0 0 0],'portable');
    if ~isequal(a,b)
        failures = failures + 1;
        if failures<=20
            fprintf('RASTER mismatch %s native=%s portable=%s\n', ...
                mat2str(lines(k,:)),mat2str(find(~a(:,:,1))'),mat2str(find(~b(:,:,1))'));
        end
    end
end
fprintf('RASTER %d mismatches among %d segments\n',failures,size(lines,1));
if strict
    assert(failures==0,'Portable raster differs from insertShape.');
end
end
