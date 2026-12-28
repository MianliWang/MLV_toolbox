function check_edge_survivors(png,actual,parent)
% Validate the bundled integer-pixel edge example independently.
% Two sets of integer vertices are mutually closer than one pixel exactly
% when the two sets are equal. Group sorted vertex sets without an NN search.
img = imread(png);
if ndims(img)==3, img=rgb2gray(img); end
chains = GetConSeg(bwmorph(~imbinarize(img),'thin',Inf));
groups = cell(1,numel(chains));
fitted = cell(size(groups));
lengths = zeros(size(groups));
for i = 1:numel(chains)
    xy = double(chains{i}(:,[2 1]));
    assert(all(xy(:)==round(xy(:))) && size(xy,1)>=2)
    parts = fitLineSegments(xy);
    lines = zeros(numel(parts),4);
    for k = 1:numel(parts)
        lines(k,:) = [parts{k}(1,:),parts{k}(end,:)];
    end
    fitted{i} = lines;
    groups{i} = key(lines);
    lengths(i) = sum(sort(sqrt(sum((lines(:,3:4)-lines(:,1:2)).^2,2))));
end
[sets,~,id] = unique(groups);
keep = false(size(groups));
for g = 1:numel(sets)
    candidates = find(id==g);
    longest = max(lengths(candidates));
    keep(candidates(find(lengths(candidates)==longest,1,'last'))) = true;
end
assert(isequal(fitted(keep),actual.contours),'Unexpected survivor coordinates or contour order')
fprintf('PASS %d fitted chains, %d unique integer vertex sets, %d retained\n', ...
        numel(chains),numel(sets),actual.numContours)
if nargin>=3
    old = cellfun(@key,parent.contours,'UniformOutput',false);
    missing = setdiff(sets,old);
    assert(isempty(setdiff(old,sets)))
    for i = 1:numel(missing)
        assert(nnz(strcmp(groups,missing{i}))>=3,'An unexpected group was missing in the parent')
    end
    fprintf('Parent missed %d entire groups with at least three duplicates\n',numel(missing))
end
end

function k = key(lines)
points = unique([lines(:,1:2);lines(:,3:4)],'rows');
k = sprintf('%d,%d|',points.');
end