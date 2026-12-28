function probe_thinning()
% Native skel behavioral examples. Coordinates serialized as row bitsets.
old = rng; restore = onCleanup(@() rng(old)); %#ok<NASGU>
rng(117);
[x,y] = meshgrid(-10:10,-8:8);
cases = {ones(7,11),ones(6,10),eye(7),ones(2),ones(3),ones(4),...
         abs(x)<=6 & abs(y)<=4,abs(x)<=5 | abs(y)<=3,...
         x.^2+y.^2<=56,abs(x)+abs(y)<=7,abs(2*x+y)<=3,...
         abs(x-y)<=1,abs(x+y)<=2,abs(x-y)<=1 | abs(y+x)<=2,...
         (abs(x)<=7 & abs(y)<=6) & (abs(x)>2 | abs(y)>2),...
         x.^2+y.^2<=56 & x.^2+y.^2>=20,...
         rand(size(x))<0.28,rand(size(x))<0.55,rand(size(x))<0.8};
for i=1:numel(cases)
    a=logical(cases{i});
    b=bwmorph(a,'skel',1); c=bwmorph(a,'skel',Inf);
    fprintf('SKEL %d %d %d',i,size(a,1),size(a,2));
    for image={a,b,c}
        values=double(image{1}) * (2.^(0:size(a,2)-1))';
        fprintf(' %x',values);
    end
    fprintf('\n');
end
end
