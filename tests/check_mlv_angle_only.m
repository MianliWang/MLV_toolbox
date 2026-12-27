function counts = check_mlv_angle_only(referenceDir)
% Run against the isolated ray fix, using the full parent's saved geometry.
% The only toolbox call made here is computeJunctionAnglesTypes.
disp(which('computeJunctionAnglesTypes'));
counts = zeros(260,4);
for i=1:260
    saved = load(fullfile(referenceDir,sprintf('ref%03d.mat',i)),'d');
    d = saved.d;
    for k = 1:numel(d.junctions)
        j = d.junctions(k);
        if numel(j.contourIDs) ~= 2, continue; end
        a = d.contours{j.contourIDs(1)}(j.segmentIDs(1),:);
        b = d.contours{j.contourIDs(2)}(j.segmentIDs(2),:);
        u = a(3:4)-a(1:2);
        v = b(3:4)-b(1:2);
        if min(norm(u),norm(v)) <= 4, continue; end
        p=j.position;
        near = min([norm(p-a(1:2)),norm(p-a(3:4))]);
        other = min([norm(p-b(1:2)),norm(p-b(3:4))]);
        if near<1e-8 && other>2
            t = b; w = v;
        elseif other<1e-8 && near>2
            t = a; w = u;
        else
            continue;
        end
        q = p-t(1:2);
        along = dot(q,w)/norm(w);
        if along<=2 || along>=norm(w)-2 || norm(q-along*w/norm(w))>1e-8,continue;end
        % Unsigned acute angle by determinant and dot product. Keep the
        % two original segment IDs and location fixed during re-scoring.
        check = atan2d(abs(det([u;v])),abs(dot(u,v)));
        fresh=computeJunctionAnglesTypes(rmfield(j,{'angles','type','minAngle','maxAngle'}),d);
        assert(isscalar(fresh));
        counts(i,:) = counts(i,:)+[1,abs(check-j.minAngle)>1e-7,abs(check-fresh.minAngle)>1e-7,~strcmp(fresh.type,'T')];
    end
end
fprintf('Eligible, baseline mismatch, candidate mismatch, non-T labels\n');
disp(sum(counts));
fprintf('Drawings with eligible junctions: %d\n',nnz(counts(:,1)));
assert(sum(counts(:,1))>0 && all(all(counts(:,3:4)==0)));
end
