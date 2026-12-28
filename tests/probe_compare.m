function probe_compare()
addpath('MLVcode'); addpath('tests/preview','-begin'); assert(nargin('renderLinedrawing')==6);
check_native_raster(false);
rng(17422);
count=0;
for k=1:90
    a = rand(43,71)<k/100;
    count=count+nnz(mlvThin(a)~=bwmorph(a,'skel',Inf));
end
fprintf('SKEL mismatch %d pixels across 90 new masks\n',count)
for k=1:8
    a=rand(79,131)<k/10;
    [f,s,d,b]=extract2DSkeletonFromBinaryImage(a,0.3);
    [~,ix]=computeGradientVectorField(b);
    save(sprintf('trial%d.mat',k),'a','f','s','d','b','ix','-v7');
end
end
