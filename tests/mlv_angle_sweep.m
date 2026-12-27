function results = mlv_angle_sweep()
% Rotate an exact right-angle T through a half turn, in one-degree steps.
% Columns give bar angle and reported minimum gap, both in degrees.
center = [32 32];
v.numContours = 2;
results = [(0:180)' zeros(181,1)];
for k = 1:size(results,1)
    t = results(k,1);
    bar = 12*[cosd(t),-sind(t)];
    stem = 12*[-sind(t),-cosd(t)];
    v.contours = {[center-bar,center+bar],[center,center+stem]};
    d = computeJunctions(v);
    assert(isscalar(d.junctions) && strcmp(d.junctions.type,'T'));
    results(k,2) = d.junctions.minAngle;
end
end
