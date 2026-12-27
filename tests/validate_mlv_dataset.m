function summary = validate_mlv_dataset(dataFile,referenceDir,reportFile)
% Recompute the Snodgrass & Vanderwart drawings, ignoring cached features.
% Optionally compare with fresh results from capture_mlv_reference.
if nargin < 2, referenceDir = ''; end
data = load(dataFile,'vecLD');
assert(numel(data.vecLD)==260,'Expected the 260 bundled object drawings.');
names = {'id','contours','segments','zero_length','junctions','angle_changes',...
    'type_changes','angle_hist_changed','old_nonfinite_curvature',...
    'new_nonfinite_curvature','curvature_hist_changed','hv_hist_changed',...
    'empty_junctions','simple_T','old_T_mismatch','new_T_mismatch','membership_changes',...
    'horizontal_segments','total_length','horizontal_length','hv_recovered'};
results = zeros(numel(data.vecLD),numel(names));
for i = 1:numel(data.vecLD)
    original = data.vecLD(i);
    raw = rmfield(original,{'orientations','lengths','contourLengths','curvatures','junctions'});
    d = computeContourProperties(raw);
    [d,h] = getContourPropertiesStats(d);
    [~,hv] = getHorizontalVerticalStats(d);
    len = vertcat(d.lengths{:});
    total = sum(len);
    assert(isequal(cellfun(@numel,h),[8 8 8 5 8]));
    assert(max(abs([sum(h{1}),sum(h{2}),sum(h{3}),sum(hv)]-total)) < 1e-8*max(1,total));
    assert(sum(h{4})==numel(d.junctions) && sum(h{5})==numel(d.junctions));
    assert(all(isfinite([d.curvatures{:}])) && isfinite(averageProperty(d,'curvature')));
    assert(max(abs(len-vertcat(original.lengths{:}))) < 1e-8);
    if isempty(referenceDir)
        % Bundled results are neither ground truth nor a fresh parent run.
        old = original;
        [~,oldH] = getContourPropertiesStats(old);
        oldHV = NaN;
    else
        ref = load(fullfile(referenceDir,sprintf('ref%03d.mat',i)),'d','h','hv');
        old = ref.d;
        oldH = ref.h;
        oldHV = ref.hv;
        assert(isequal(old.contours,d.contours) && isequal(old.lengths,d.lengths));
        assert(isequal(old.orientations,d.orientations));
        assert(isequal(oldH(1:2),h(1:2)));
    end
    assert(numel(old.junctions)==numel(d.junctions));
    changes = 0; labels = 0; membership = 0; simple = 0; mismatch = [0 0];
    if ~isempty(d.junctions)
        % Match by position, independent of the enumeration order.
        [a,idx] = sortrows(vertcat(old.junctions.position));
        [b,jdx] = sortrows(vertcat(d.junctions.position));
        assert(max(abs(a(:)-b(:))) < 1e-8);
        for k = 1:numel(idx)
            before = old.junctions(idx(k));
            after = d.junctions(jdx(k));
            oldIDs = sortrows([before.contourIDs(:),before.segmentIDs(:)]);
            newIDs = sortrows([after.contourIDs(:),after.segmentIDs(:)]);
            sameSegments = isequal(oldIDs,newIDs);
            membership = membership + ~sameSegments;
            changes = changes + (abs(before.minAngle-after.minAngle)>1e-9);
            labels = labels + ~strcmp(before.type,after.type);
            angle = directT(d,after);
            if sameSegments && isfinite(angle)
                simple = simple+1;
                mismatch = mismatch + (abs([before.minAngle,after.minAngle]-angle)>1e-7);
            end
        end
        angleHistChanged = ~isequal(oldH{5},h{5});
    else
        angleHistChanged = false; % count dimension repairs separately
    end
    xy = vertcat(d.contours{:});
    dx = xy(:,3)-xy(:,1);
    dy = xy(:,4)-xy(:,2);
    horizontal = (dy==0 & dx~=0);
    mass = sum(abs(dx(horizontal)));
    assert(abs(sum(hv)-sum(hypot(dx,dy))) < 1e-7);
    recovered = sum(hv)-sum(oldHV);
    hvChanged = ~isequal(oldHV,hv);
    if isempty(referenceDir)
        hvChanged = NaN;
    else
        assert(abs(recovered-mass) < 1e-7);
    end
    results(i,:) = [i d.numContours numel(len) nnz(len==0) numel(d.junctions) ...
        changes labels angleHistChanged nnz(~isfinite([old.curvatures{:}])) ...
        nnz(~isfinite([d.curvatures{:}])) ~isequal(oldH{3},h{3}) hvChanged ...
        isempty(d.junctions) simple mismatch membership nnz(horizontal) total mass recovered];
end
summary = struct();
for col = 2:numel(names)
    summary.(names{col}) = sum(results(:,col));
end
summary.drawings = size(results,1);
summary.drawings_with_angle_changes = nnz(results(:,6));
summary.drawings_with_type_changes = nnz(results(:,7));
summary.drawings_with_zero_lengths = nnz(results(:,4));
summary.drawings_with_simple_T = nnz(results(:,14));
assert(summary.simple_T > 0 && summary.new_T_mismatch == 0);
if nargin >= 3
    fid = fopen(reportFile,'w');
    assert(fid~=-1);
    cleanup = onCleanup(@()fclose(fid)); %#ok<NASGU>
    fprintf(fid,'%s\n',strjoin(names,','));
    fmt = [repmat('%.15g,',1,numel(names)-1) '%.15g\n'];
    fprintf(fid,fmt,results');
end
disp(summary);
end

function angle = directT(d,j)
% Independent check on simple T geometries. No stored angle, label or
% orientation enters this selection. One ray ends exactly at p and the
% other segment passes through p, well away from either endpoint.
angle = NaN;
if numel(j.segmentIDs)~=2, return; end
v = zeros(2,2);
isEnd = false(1,2);
for r = 1:2
    s = d.contours{j.contourIDs(r)}(j.segmentIDs(r),:);
    v(r,:) = s(3:4)-s(1:2);
    rel = j.position-s(1:2);
    L = norm(v(r,:));
    if L <= 4, return; end
    if min(norm(rel),norm(j.position-s(3:4))) < 1e-8
        isEnd(r) = true;
    else
        along = dot(rel,v(r,:))/L;
        off = abs(rel(1)*v(r,2)-rel(2)*v(r,1))/L;
        if along<=2 || along>=L-2 || off>1e-8, return; end
    end
end
if nnz(isEnd)~=1, return; end
% The smaller angle between two unoriented lines, by the dot product.
angle = acosd(min(1,abs(dot(v(1,:),v(2,:)))/(norm(v(1,:))*norm(v(2,:)))));
end
