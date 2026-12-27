function test_mlv_junctions()
% Geometric fixtures and comparison with exhaustive pair enumeration.
out = computeJunctions(drawing({[1 1 11 11], [6 6 11 1]}));
assert(isequal(computeJunctions(rmfield(out,'contourLengths')),out));
arrow = computeJunctions(drawing({[10 10 20 10],[10 10 15 5],[10 10 10 1]}));
assert(strcmp(arrow.junctions.type,'Arrow') && arrow.junctions.maxAngle == 270);
x = computeJunctions(drawing({[1 6 11 6],[6 1 6 11]}));
assert(strcmp(x.junctions.type,'X') && all(x.junctions.angles == 90));
star = computeJunctions(drawing({[1 6 11 6],[6 1 6 11],[1 1 11 11]}));
assert(strcmp(star.junctions.type,'Star') && numel(star.junctions.angles) == 6);
assert(sum(star.junctions.angles) == 360);
multi = computeJunctions(drawing({[1 6 21 6],[6 6 6 11],[16 1 16 11]}));
assert(isequal({multi.junctions.type},{'T','X'}));
assert(isequal(vertcat(multi.junctions.position),[6 6;16 6]));

% Empty drawing, self crossing, parallel contours, two-ray L.
for contours = {{},{[1 1 11 11;11 11 11 1;11 1 1 11]}, ...
        {[1 1 11 1],[1 2 11 2]},{[1 1 11 1],[11 1 11 11]}}
    out = computeJunctions(drawing(contours{1}));
    assert(isempty(out.junctions) && isfield(out.junctions,'type'));
    assert(isfield(out.junctions,'minAngle'));
end

% A and B are far apart but C touches both. Merging must be independent
% of the order in which the three pairwise detections arrive.
raw = struct('position',{[1 1],[5 1],[3 1]}, ...
             'contourIDs',{[1 2],[3 4],[4 5]},'segmentIDs',{[1 1],[1 1],[1 1]});
for order = perms(1:3)'
    merged = cleanupJunctions(raw(order));
    assert(isscalar(merged) && isequal(merged.position,[3 1]));
    assert(isequal(sort(merged.contourIDs),1:5));
end
assert(numel(cleanupJunctions(raw,1.99)) == 3);

% Direct calls have documented defaults (RE=.3, AE=2). The detector
% supplies its own stricter default of one pixel.
a = [1 1 11 1];
b = [12.5 1 12.5 11];
assert(isequal(lineIntersection(a,b),[12.5 1]));
assert(isempty(lineIntersection(a,b,.1)));
assert(isempty(detectJunctions(drawing({a,b}))));
assert(isempty(lineIntersection(a,[2 1 4 1])));
assert(isempty(lineIntersection(a,[2 1 2 1])));
assert(isequal(lineIntersection([1 10 11 10],[12 11 12 21],.3,1),[12 10]));
% This warning identifier was removed from recent MATLAB versions.
if exist('OCTAVE_VERSION','builtin')
    state = warning('query','MATLAB:divideByZero');
    restore = onCleanup(@() warning(state.state,state.identifier)); %#ok<NASGU>
    warning('on','MATLAB:divideByZero');
    lineIntersection(a,[1 2 11 2]);
    after = warning('query','MATLAB:divideByZero');
    assert(strcmp(after.state,'on'));
end

% The bounding-box filter must preserve all candidates accepted by
% lineIntersection, including near misses, and their enumeration order.
v = drawing({[1 10 11 10;11 10 19 18],[12 11 12 21], ...
             [4 1 4 20;4 20 14 10],[20 50 22 55], ...
             [4 9 4.5 9.5],[1 3 14 3;14 3 14 20],[2 2 2 2]});
assert(isequal(detectJunctions(v),exhaustive(v,1,.3)));
for params = [0 0; .25 .1; 1 .3; 2 .05; 4 .5]'
    AE = params(1);
    RE = params(2);
    assert(isequal(detectJunctions(v,AE,RE),exhaustive(v,AE,RE)));
end
end

function v = drawing(contours)
v.numContours = numel(contours);
v.contours = contours;
end

function j = exhaustive(v,AE,RE)
v = computeLength(v);
j = struct('position',{},'contourIDs',{},'segmentIDs',{});
for c = 1:v.numContours
    if v.contourLengths(c) < AE, continue; end
    for s = 1:size(v.contours{c},1)
        for d = c+1:v.numContours
            if v.contourLengths(d) < AE, continue; end
            for t = 1:size(v.contours{d},1)
                pos = lineIntersection(v.contours{c}(s,:),v.contours{d}(t,:),RE,AE);
                if ~isempty(pos)
                    j(end+1) = struct('position',pos,'contourIDs',[c,d],'segmentIDs',[s,t]);
                end
            end
        end
    end
end
end
