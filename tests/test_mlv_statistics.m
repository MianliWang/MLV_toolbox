function test_mlv_statistics()
% Synthetic contours with known lengths. Precompute junctions so these
% checks are independent of the intersection detector.
ld.imsize = [20 20];
ld.contours = {[2 3 15 3],[11 1 11 5]};
ld.numContours = 2;
ld.junctions = [];
stats = {'orientation','horver','length','curvature','junctions'};
[s,h,b,names] = getContourPropertiesStats(ld,stats);
assert(isequal(names,{'ori','horver','len','curv','juncType','juncAngle'}));
assert(isequal(cellfun(@numel,h),[8 8 8 8 5 8]));
assert(isequal(cellfun(@numel,b),cellfun(@numel,h)));
assert(isequal(h{1},[13 0 0 0 4 0 0 0]));
assert(isequal(h{2},[4 0 0 0 0 0 0 13]));
assert(isequal(h{4},[17 zeros(1,7)]));
assert(all(cellfun(@sum,h) == [17 17 17 17 0 0]));
assert(isequal(s.normJunctionAngleHistogram,zeros(1,8)));
assert(isequal(s.normJunctionContourHistograms,zeros(2,5)));
assert(all(abs(sum(s.normLengthHistograms,2) - 10000) < 1e-9));
assert(abs(sum(s.normSumCurvatureHistogram) - 10000) < 1e-9);
assert(abs(sum(s.normSumOrientationHistogram) - 10000) < 1e-9);

% Reverse the horizontal segment and vary the number of bins.
ld.contours{1} = [15 3 2 3];
for count = [1 2 3 7 8 11 32]
    [~,hv,centers] = getHorizontalVerticalStats(ld,count);
    assert(numel(centers) == count && sum(hv) == 17);
    assert(count == 1 || (hv(1) == 4 && hv(end) == 13));
    [j,h,b] = getJunctionStats(ld,count,{'X','T'});
    assert(isequal(h,{zeros(1,2),zeros(1,count)}));
    assert(isequal(cellfun(@numel,b),[2 count]));
    assert(isequal(j.junctionAngleHistogram,h{2}));
end

% hist's legacy convention puts a midpoint into the lower bin.
ld.junctions = struct('minAngle',90,'type','X','contourIDs',[1 2]);
[j,h] = getJunctionStats(ld,8,{'T','X'});
assert(isequal(h,{[0 1],[0 0 0 0 0 1 0 0]}));
assert(isequal(j.junctionContourHistograms,[0 1;0 1]));
assert(abs(j.normJunctionTypeHistogram(2) - 10000/17) < 1e-9);
j.contourLengths = j.contourLengths.';
[j,h] = getJunctionStats(j,1,'X');
assert(isequal(h,{1,1}));
assert(isequal(size(j.normJunctionContourHistograms),[2 1]));

% Allow trigonometric roundoff, but keep genuine above-edge gaps.
edge = ld;
edge.junctions = repmat(ld.junctions,1,6);
edge.junctions(1).minAngle = 90-eps(360);
edge.junctions(2).minAngle = 90+eps(360);
% Snodgrass drawing 27, junction 52 on two math libraries.
edge.junctions(3).minAngle = 90.000000000000227;
edge.junctions(4).minAngle = 90.000000000000242;
edge.junctions(5).minAngle = 90+2e-12;
edge.junctions(6).minAngle = 90+1e-10;
[e,h] = getJunctionStats(edge);
assert(isequal(h{2},[0 0 0 0 0 4 2 0]));
assert(isequal(e.junctions,edge.junctions));

% Whole contour length vs. segment length, with exact internal bin edges.
turn = ld;
turn.numContours = 1;
turn.contours = {[1 1 5 1; 5 1 5 4]};
turn.junctions = [];
[~,h] = getLengthStats(turn,2,[0 15]);
assert(isequal(h,[0 7]));
turn.curvatures = {[0 3]};
[~,h] = getCurvatureStats(turn,2,[0 15]);
assert(isequal(h,[4 3]));
[~,h,b] = getCurvatureStats(turn,uint8(3),[0 0]);
assert(isequal(h,[0 0 7]) && isequal(b,[0 0 0]));
for fn = {@getOrientationStats,@getHorizontalVerticalStats,@getLengthStats,@getCurvatureStats}
    [~,h,b] = fn{1}(turn,uint8(8));
    assert(numel(b) == 8 && sum(h) == 7);
end

% Missing MAT projections need a zero row and no artificial bin counts.
ld.mirror = {[NaN 0.125 0.5 0.99 Inf],[NaN NaN]};
[m,h] = getMATpropertyStats(ld,'mirror',4);
assert(isequal(h,[1 1 0 1]));
assert(isequal(m.mirrorHistograms(2,:),zeros(1,4)));
[~,h] = getMATpropertyStats(ld,'mirror',1);
assert(isequal(h,3));

% Empty drawing and degenerate contour, including zero denominators.
for count = [0 1]
    blank.numContours = count;
    blank.imsize = [1 1];
    blank.contours = repmat({[1 1 1 1]},1,count);
    blank.junctions = [];
    blank.mirror = repmat({NaN},1,count);
    [z,h,b] = getContourPropertiesStats(blank,stats);
    assert(isequal(b{3},2 * ones(1,8)));
    assert(all(cellfun(@sum,h) == 0));
    z = getMATpropertyStats(z,'mirror');
    for name = {'normLengthHistograms','normOrientationHistograms',...
            'normCurvatureHistograms','mirrorNormHistograms'}
        assert(isequal(z.(name{1}),zeros(count,8)));
    end
    for name = {'normSumLengthHistogram','normSumOrientationHistogram',...
            'normSumCurvatureHistogram','mirrorNormSumHistogram'}
        assert(isequal(z.(name{1}),zeros(1,8)));
    end
end

if exist('OCTAVE_VERSION','builtin') && isempty(which('table'))
    fprintf('SKIP tables (load the Octave datatypes package to enable).\n');
else
    checkTables(s);
end
end

function checkTables(s)
% Both orientations of a struct array without an originalImage field.
for drawings = {[s s],[s;s]}
    tt = allLDHistogramsToTable(drawings{1},...
        {'junctionTypeHistogram','junctionAngleHistogram'},{'juncType','juncAngle'});
    assert(isequal(size(tt),[2 13]));
    assert(all(tt.juncType_Star == 0) && all(tt.juncAngle_8 == 0));
end
t = histogramToTable([1 2],'ori',single([0 90]));
assert(isequal(t.Properties.VariableNames,{'ori_0','ori_90'}));
t = histogramToTable(1,'juncType','T');
assert(t.juncType_T == 1);

% Exercise the scene-export API inside an isolated directory.
original = pwd;
originalPath = path;
folder = tempname;
mkdir(folder);
restore = onCleanup(@() removeTestFolder(original,originalPath,folder)); %#ok<NASGU>
addpath(fileparts(which('saveSceneLDsToTable')));
cd(folder);
for name = {'beaches','cities','forests','highways','mountains','offices'}
    vecLD = s;
    vecLD.originalImage = [name{1},'.jpg'];
    save([name{1},'_vecLD.mat'],'vecLD','-v7');
end
[tt,drawings] = saveSceneLDsToTable('example.csv');
assert(isequal(size(tt),[6 46]));
assert(all(tt.horver_8 == 13) && all(tt.horver_1 == 4));
if exist('OCTAVE_VERSION','builtin') && isempty(which('writetable'))
    copy = csv2table('example.csv');
else
    copy = readtable('example.csv');
end
assert(isequal(size(copy),size(tt)));
assert(isequal(copy.horver_8,tt.horver_8));
saved = load('statsLDs.mat','statsLDs');
assert(numel(drawings) == 6 && isequaln(drawings,saved.statsLDs));
end

function removeTestFolder(original,originalPath,folder)
cd(original);
path(originalPath);
rmdir(folder,'s');
end
