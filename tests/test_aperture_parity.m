function test_aperture_parity
% Boundary cases shared with the Python aperture tests.
% The tangent at (13, 14) has direction (4, -3).
for line = [9 17 17 11; 13 14 16 18; 13 14 17 11].'
    assert(isempty(clip(line.')));
    assert(isempty(clip(line([3 4 1 2]).')));
end

lines = [10 10 13 14; 13 14 10 11];
assert(isequal(clip(lines), {lines}));
assert(isequal(clip([13 14 4 2]), {[13 14 7 6]}));
% A trip outside splits a contour even when it retraces.
assert(isequal(clip([10 10 16 18; 16 18 10 10]), ...
    {[10 10 13 14], [13 14 10 10]}));
assert(isequal(clip([10 10 13 14; 13 14 16 18; 16 18 13 14; 13 14 10 10]), ...
    {[10 10 13 14], [13 14 10 10]}));

y = 15-1e-8;
chord = clip([0 y 20 y]);
half = sqrt((15-y)*(y-5));
assert(max(abs(chord{1}-[10-half y 10+half y])) < 1e-10);
assert(isempty(clip([0 15+1e-8 20 15+1e-8])));
lines = [10 10 10+eps(10) 10];
assert(isequal(clip(lines), {lines}));

d = drawing([1 5.5 20 5.5]);
d.imsize = uint16([21 11]);
actual = applyCircularAperture(d);
assert(isequal(actual.contours, {[5 5.5 16 5.5]}));
end

function contours = clip(lines)
out = applyCircularAperture(drawing(lines),5);
contours = out.contours;
end

function d = drawing(lines)
d = struct('imsize',[20 20],'numContours',1,'contours',{{lines}}, ...
           'originalImage','test','lineMethod','synthetic');
end
