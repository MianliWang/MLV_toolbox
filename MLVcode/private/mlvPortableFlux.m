function flux = mlvPortableFlux(D,IDX,normals)
%MLVPORTABLEFLUX Unit-radius form of computeAOF, vectorized in blocks.
% Keep one-based centers and addition order for half-cell decisions.
[m,n] = size(D);
flux = zeros(m,n);
[rows,cols] = find(D > -1.5 & isfinite(D));
keep = rows > 1 & rows < m-1 & cols > 1 & cols < n-1;
rows = rows(keep);
cols = cols(keep);
block = 65536;
for start = 1:block:numel(rows)
    range = start:min(start+block-1,numel(rows));
    i = rows(range);
    j = cols(range);
    total = zeros(size(i));
    for k = 1:size(normals,1)
        nx = normals(k,1);
        ny = normals(k,2);
        x = i + nx + 0.5;
        y = j + ny + 0.5;
        near = double(IDX(floor(x) + (floor(y)-1)*m)) - 1;
        dx = mod(near,m) + 1 - x;
        dy = floor(near/m) + 1 - y;
        len = hypot(dx,dy);
        len(len == 0 | near < 0) = Inf;
        total = total + (dx*nx + dy*ny)./len;
    end
    flux(i + (j-1)*m) = total;
end
end
