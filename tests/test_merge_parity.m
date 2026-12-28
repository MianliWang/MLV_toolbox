function test_merge_parity()
% Analytic fixtures shared with pyMLV and non-transitive duplicate chains.
horizontal = [0 0 8 0];
reverse = [8 0 0 0];
short = [0 0 7.5 0];
other = [11 8 14 9];
% Longest first. A tie selects the last copy, preserving output order.
check({short,horizontal,short},{horizontal},1);
check({horizontal,other,horizontal,reverse},{other,reverse},1);
check({horizontal,horizontal,horizontal},{horizontal},1);
check({[0 0 4 0;4 0 8 0],reverse},{reverse},1);
% Different summation orders used to give one copy a spurious lead.
spokes = [zeros(9,2) [25 19;11 23;13 12;25 13;17 24;19 14;20 9;7 16;6 22]];
check({spokes,flipud(spokes)},{flipud(spokes)},1);
check({flipud(spokes),spokes},{spokes},1);
% A rejected middle copy cannot remove a second, distinct survivor.
mid = [0 0.75 8 0.75];
far = [0 1.5 8 1.5];
check({horizontal,mid,far},{horizontal,far},1);
check({horizontal,far,mid},{mid},1);

% The duplicate test requires strict Euclidean distance < 1, not <= 1.
for delta = [1-eps(1)/2,1,1+eps(1)]
    shifted = [0 delta 8 delta];
    if delta < 1
        check({horizontal,shifted},{shifted},1);
    else
        check({horizontal,shifted},{horizontal,shifted},1);
    end
end
diagonal = [0.6 0.8 8.6 0.8];
check({horizontal,diagonal},{horizontal,diagonal},1);
% Identical extrema do not imply that the interior vertices are covered.
% The first endpoint before the gap must participate in both comparisons.
gap = [0 0 4 0;8 0 8 0];
check({gap,horizontal},{gap,horizontal},1);
check({horizontal,gap},{horizontal,gap},1);
check({[0 2 3 2;3 2 4 2;9 2 14 2]},{[0 2 4 2;9 2 14 2]},1);

% Inclusive line-fit threshold, shared bend and the two-point tail rule.
bend = [0 0 1 1;1 1 2 0;2 0 3 0;3 0 3 9];
check({bend},{[0 0 3 9]},1);
check({bend},{[0 0 1 1;1 1 3 9]},0.99);
check({uint16([600 400 600 100;600 100 200 100])},{[600 400 200 100]},1);
check({[],other},{zeros(0,4),other},1);
check({},{},1);
for invalid = [-1 NaN Inf]
    rejected = false;
    try
        mergeLineSegments(struct('numContours',0,'contours',{{}}),invalid);
    catch
        rejected = true;
    end
    assert(rejected);
end
end

function check(input,expected,threshold)
d.originalImage = 'generated';
d.lineMethod = 'test';
d.imsize = [640 480];
d.numContours = numel(input);
d.contours = input;
d.lengths = 'stale';
d.junctions = 'stale';
out = mergeLineSegments(d,threshold);
assert(out.numContours==numel(expected) && isequal(out.contours,expected));
assert(isequal(out.imsize,d.imsize) && strcmp(out.originalImage,d.originalImage));
assert(~isfield(out,'lengths') && ~isfield(out,'junctions'));
end
