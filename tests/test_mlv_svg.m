function test_mlv_svg()
% Exercise the public SVG reader, including XML parsing and nested transforms.
tol = 1e-10;
v = readSVG(['<line x1="10" y1="20" x2="13" y2="20" transform="rotate(90,10,20)"/>' ...
    '<g transform="translate(6,9),  scale (2)">' ...
    '<line x1="1" y1="1" x2="2" y2="2" transform="rotate(-90 1 1)"/></g>']);
assert(isequal(v.contours{1},[10 20 10 23]));
assert(isequal(v.contours{2},[8 11 10 9]));

% SVG coordinate lists accept commas, spaces and mixed separators.
v = readSVG(['<polyline points="1,2 3,4 5,6"/>' ...
    '<polygon points="1,2,3,4,5,6"/><polygon points=""/>'], '0, 0,200,100');
assert(isequal(v.imsize,[200 100]) && v.numContours == 2);
assert(isequal(v.contours{1},[1 2 3 4;3 4 5 6]));
assert(isequal(v.contours{2},[1 2 3 4;3 4 5 6;5 6 1 2]));

% Omitted coordinates default to zero.
v = readSVG(['<line x2="3" y2="4"/><rect width="3" height="4"/>' ...
    '<circle r="2"/><ellipse rx="3" ry="4"/>']);
assert(isequal(v.contours{1},[0 0 3 4]));
assert(isequal(v.contours{2},[0 0 3 0;3 0 3 4;3 4 0 4;0 4 0 0]));
assert(isequal(v.contours{3}(1,1:2),[2 0]));
assert(isequal(v.contours{4}(1,1:2),[3 0]));

% A zero radius produces a line. Coincident endpoints contribute no
% segments and must not consume the next relative or implicit command.
v = readSVG(['<path d="M1 2 A1 2 0 0 1 1 2 Z M5 5 L7 5"/>' ...
    '<path d="M1 2 a0 3 0 0 1 4 0 2 2 0 0 1 0 0 5 0 0 0 1 1 3 h2"/>']);
assert(v.numContours == 2 && isequal(v.contours{1},[5 5 7 5]));
assert(isequal(v.contours{2},[1 2 5 2;5 2 6 5;6 5 8 5]));
v = readSVG('<path d="M3 4 A1 2 0 0 0 3 4 Z"/>');
assert(v.numContours == 0 && isequal(v.imsize,[0 0]));

% Radii [1,2] must grow to [5,10] to span a ten-unit chord.
v = readSVG(['<path d="M1 15 A1 2 0 0 1 11 15"/>' ...
    '<path d="M1 15 a-2 -1 90 0 1 10 0"/>']);
arc = v.contours{1};
assert(isreal(arc) && all(isfinite(arc(:))));
assert(isequal([arc(1,1:2) arc(end,3:4)],[1 15 11 15]));
assert(max(abs(((arc(:,1)-6)/5).^2 + ((arc(:,2)-15)/10).^2 - 1)) < tol);
assert(abs(min(arc(:,2))-5) < tol);
rotated = v.contours{2};
assert(isequal(size(arc),size(rotated)) && max(abs(arc(:)-rotated(:))) < tol);

% Reversing sweep reflects a semicircle without changing its sampling.
v = readSVG(['<path d="M1 50 A50 50 0 0 1 101 50"/>' ...
    '<path d="M1 50 A50 50 0 0 0 101 50"/>']);
cw = v.contours{1};
ccw = v.contours{2};
assert(size(cw,1) > 4 && isequal(size(cw),size(ccw)));
ccw(:,[2 4]) = 100 - ccw(:,[2 4]);
assert(max(abs(cw(:)-ccw(:))) < tol);

% Independent forward parameterization of 72 arcs. Recover all samples
% from just endpoints, radii, axis rotation and the two SVG flags.
paths = {};
expected = {};
for radii = [31 17 5;8 13 11]
    for rot = 0:30:150
        A = [cosd(rot) -sind(rot);sind(rot) cosd(rot)] * diag(radii);
        for sweep = [67 -67 241 -241]
            angles = [12 12+sweep];
            p = A * [cosd(angles); sind(angles)] + [50 50;60 60];
            paths{end+1} = sprintf('<path d="M%.17g %.17g A%g %g %d %d %d %.17g %.17g"/>', ...
                p(1,1),p(2,1),radii(1),radii(2),rot,abs(sweep)>180,sweep>0,p(1,2),p(2,2));
            expected{end+1} = struct('axes',A,'sweep',sweep);
        end
    end
end
v = readSVG([paths{:}]);
assert(v.numContours == numel(expected));
for k = 1:v.numContours
    c = v.contours{k};
    angles = linspace(12,12+expected{k}.sweep,size(c,1)+1);
    p = expected{k}.axes * [cosd(angles); sind(angles)] + repmat([50;60],1,numel(angles));
    actual = [c(:,1:2); c(end,3:4)]';
    assert(max(abs(actual(:)-p(:))) < tol);
    assert(isequal(c(1:end-1,3:4),c(2:end,1:2)));
end

% Preserve the bundled demo's rectangles, polygon, Bezier path and lines.
root = fileparts(fileparts(mfilename('fullpath')));
file = fullfile(root,'demos','testPatterns.svg');
v = importSVG(file);
assert(isequal(v.imsize,[93.21 403.32]) && v.numContours == 12);
assert(isequal(cellfun(@(c) size(c,1),v.contours),[4 4 1 1 1 1 10 80 1 1 1 1]));
for k = 1:v.numContours
    c = v.contours{k};
    assert(size(c,2) == 4 && all(isfinite(c(:))));
    assert(isequal(c(1:end-1,3:4),c(2:end,1:2)));
end
end

function v = readSVG(body,viewBox)
file = [tempname '.svg'];
fid = fopen(file,'wt');
assert(fid ~= -1);
cleanup = onCleanup(@() delete(file)); %#ok<NASGU>
attr = '';
if nargin == 2
    attr = [' viewBox="' viewBox '"'];
end
fprintf(fid,'<svg xmlns="http://www.w3.org/2000/svg"%s>%s</svg>',attr,body);
fclose(fid);
v = importSVG(file);
end
