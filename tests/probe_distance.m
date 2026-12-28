function probe_distance()
rng(272);
for k=1:6
    a=rand(17,21)<k/23;
    [d,idx]=bwdist(a);
    fprintf('EDT %d %s %s %s\n',k,class(d),mat2str(find(a)'),mat2str(idx(:)'));
end
end
