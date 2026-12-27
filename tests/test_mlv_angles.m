function test_mlv_angles()
% Check outgoing rays independently of the detector optimizations.
tol = 1e-9;
sweep = mlv_angle_sweep();
assert(max(abs(sweep(:,2)-90)) < tol);

% Oblique T: one interior crossing and one endpoint, with image y down.
v = drawing({[1 1 11 11], [6 6 11 1]});
out = computeJunctions(v);
j = out.junctions;
assert(isscalar(j) && strcmp(j.type,'T'));
assert(isequal(j.position,[6 6]) && isequal(sort(j.angles),[90 90 180]));
assert(j.minAngle == 90 && j.maxAngle == 180);

% Rotating a T, reversing either segment, or changing their order must
% preserve the gaps. A non-right T catches accidental axis reflections.
p = [30 30];
for theta = 0:15:165
    direction = 10 * [cosd(theta) -sind(theta)];
    branch = 10 * [cosd(theta+65) -sind(theta+65)];
    bar = [p-direction p+direction];
    stem = [p p+branch];
    for pair = {{bar,stem},{stem,bar([3 4 1 2])},{stem([3 4 1 2]),bar}}
        out = computeJunctions(drawing(pair{1}));
        j = out.junctions;
        assert(isscalar(j) && strcmp(j.type,'T'));
        assert(max(abs(sort(j.angles)-[65 115 180])) < tol);
    end
end

% Both ends of the short ray are within 2 pixels. Reversing its order
% must not turn a Y into an Arrow.
v = drawing({[10 10 20 10],[10 10 5 2],[10 10 9 11]});
first = computeJunctions(v);
v.contours{3} = [9 11 10 10];
second = computeJunctions(v);
assert(strcmp(first.junctions.type,'Y') && strcmp(second.junctions.type,'Y'));
assert(max(abs(first.junctions.angles-second.junctions.angles)) < tol);

end

function v = drawing(contours)
v.numContours = numel(contours);
v.contours = contours;
end
