function test_mlv_geometry()
% Analytic fixtures and repeatable randomized checks for vector drawings.
original = rng;
restore = onCleanup(@()rng(original)); %#ok<NASGU>
rng(173);
tol = 1e-9;
v = drawing({[1 8 4 8;4 8 4 8;4 8 4 4],[8 5 8 5]});
x = computeCurvature(v);
assert(isequal(x.lengths{1},[3;0;4]));
assert(isequal(x.curvatures{1},[30 0 22.5]) && x.curvatures{2}==0);
assert(abs(averageProperty(x,'curvature')-180/7)<tol);
x.curvatures{1}(2) = Inf; % previously saved data
assert(abs(averageProperty(x,'curvature')-180/7)<tol);
[clean,index] = removeZeroLengthContours(x);
assert(isequal(index,2) && clean.numContours == 1);
x = computeCurvature(drawing({[0 1 1 2;1 2 2 1]}));
assert(max(abs(x.curvatures{1}-90/sqrt(2)))<tol);
% Keep tiny positive steps distinct from repeated vertices. Reversing the
% drawing tests the shared final turn and both length denominators.
h = 2^-43;
lines = [-h 0 0 0;0 0 0 0;0 0 4 3];
turn = atan2d(3,4);
x = computeCurvature(drawing({lines,lines(end:-1:1,[3 4 1 2])}));
assert(isequal(x.lengths{1},[h;0;5]));
assert(max(abs(x.curvatures{1}.*[h 1 5]-[turn 0 turn])) < 1e-13);
assert(isequal(x.curvatures{1},fliplr(x.curvatures{2})));
for a = 0:0.5:180
    x = computeCurvature(drawing({[-h 0 0 0;0 0 cosd(a) sind(a)]}));
    assert(abs(x.curvatures{1}(1)*h-a) < 1e-13);
end
% A very small turn near 360 degrees is lost by subtracting orientations.
x = computeCurvature(drawing({[-h 0 0 0;0 0 1 h*1e-4]}));
assert(abs(x.curvatures{1}(1)-1e-4*180/pi) < 1e-16);
v = drawing({uint16([11 11 1 1]),uint16([6 6 11 1])});
x = computeContourProperties(v);
assert(isequal(x.contours,v.contours) && x.orientations{1}==135);
assert(abs(x.contourLengths(1)-sqrt(200))<tol && x.junctions.minAngle==90);
v = drawing({[5 5 10 5],[10 6 5 6],[7 15 7 5]});
x = computeOrientation(v);
assert(averageProperty(x,'orientation')==45);
if ~exist('OCTAVE_VERSION','builtin')
    z = computeContourProperties(v,string({'orientation','length'}));
    assert(isfield(z,'orientations') && isfield(z,'lengths'));
end
v.contours{1} = [10 5 5 5];
assert(averageProperty(computeOrientation(v),'orientation')==45);
% An entire visible chord with both endpoints outside, a tangent and a
% continuous run which enters, visits an inside vertex and leaves.
x = applyCircularAperture(drawing({[1 10 19 10],[1 15 19 15],...
    [1 10 10 10;10 10 10 19]}),5);
assert(x.numContours == 2 && isequal(x.contours{1},[5 10 15 10]));
assert(isequal(x.contours{2},[5 10 10 10;10 10 10 15]));
x = applyCircularAperture(drawing({[10 10 19 10;19 10 10 12]}),5);
assert(x.numContours==2); % gap outside the aperture
x = applyCircularAperture(drawing({[5 10 15 10;15 10 19 10]}),5);
assert(isequal(x.contours,{[5 10 15 10]}));
for k = 1:100
    angle = 360*rand;
    u = [cosd(angle), sind(angle)];
    off = (2*rand-1)*4.99;
    p = [10 10]+off*[-u(2),u(1)];
    v = drawing({[p-8*u p+8*u]});
    x = computeLength(applyCircularAperture(v,5));
    assert(x.numContours==1 && abs(x.contourLengths-2*sqrt(25-off^2))<tol);
    rotated = rotateLinedrawing(rotateLinedrawing(v,angle),-angle);
    assert(max(abs(rotated.contours{1}-v.contours{1}))<tol);
end

v = drawing({[1.2 1.6 14.9 18.1]});
for k = 1:40
    x = randomlyShiftContours(v,[3.2 8]);
    delta = x.contours{1}-v.contours{1};
    assert(all(x.contours{1}>=1) && all(x.contours{1}<=20));
    assert(all(abs(delta)<= [3.2 8 3.2 8]));
    assert(norm(delta(1:2)-delta(3:4))<tol);
end

% A loop returning to the last cut still contains a positive length tail.
v = drawing({uint16([1 1 4 1;4 1 4 4;4 4 4 1])});
v.junctions = struct('position',[4 1],'contourIDs',1,'segmentIDs',1);
x = segmentContoursAtJunctions(v);
assert(x.numContours==2 && isequal(x.contours{2},[4 1 4 4;4 4 4 1]));
v.junctions.position = [2.5 1];
x = segmentContoursAtJunctions(v);
assert(isequal(x.contours{1},[1 1 2.5 1]));

% Compare arc-length budgets on an exact tie and an oversized contour.
for lengths = {[2 2 2 2],[2 3 9],[1 2 3 4],[8]}
    l = lengths{1};
    contours = cell(1,numel(l));
    for c = 1:numel(l), contours{c} = [1 4*c 1+l(c) 4*c]; end
    v = getLengthStats(drawing(contours));
    for f = [0 .2 .5 .8 1]
        [a,b] = splitLDbyProperties(v,'length',f);
        [c,d] = splitLDbyHistogramWeights(v,'length',f,{ones(8,1)});
        assert(isequal(a.contours,c.contours) && isequal(b.contours,d.contours));
        assert(max(sum(a.contourLengths),sum(b.contourLengths)) <= f*sum(l)+tol);
        if f<=.5
            assert(isempty(intersect(cellfun(@(s)s(2),a.contours),cellfun(@(s)s(2),b.contours))));
        end
        if f==.5 && isequal(l,[2 2 2 2])
            assert(isequal(a.contours,contours(3:4)) && isequal(b.contours,contours(1:2)));
        end
    end
end

% Boundaries at 25% or 75% and interpolated cuts on a longer polyline.
for knots = {[1 3 9],[1 3 7 9],[1 2 3 4 9],[1 9],[1 3 3 7 9]}
    p = knots{1}';
    v = drawing({[p(1:end-1),ones(numel(p)-1,1),p(2:end),ones(numel(p)-1,1)]});
    [a,b] = splitLDmiddleSegmentsVsJunctions(v);
    a = computeLength(a); b = computeLength(b);
    assert(isequal(a.contourLengths,4) && isequal(b.contourLengths,[2;2]));
    assert(all(vertcat(a.lengths{:},b.lengths{:})>0));
end
v = drawing({[1 10 19 10],[10 10 10 19]});
pieces = computeLength(segmentContoursAtJunctions(v));
assert(isequal(pieces.contourLengths,[9;9;9]));
end

function v = drawing(contours)
v.originalImage = 'generated';
v.lineMethod = 'test';
v.imsize = [20 20];
v.numContours = numel(contours);
v.contours = contours;
end
