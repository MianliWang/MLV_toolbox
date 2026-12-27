function capture_mlv_reference(dataFile,outputDir)
% Start a fresh session with only the unmodified MLVcode on the path.
% The snapshot is local and includes the drawings. Do not commit it.
if ~exist(outputDir,'dir'), mkdir(outputDir); end
data = load(dataFile,'vecLD');
fprintf('Computing the baseline with %s\n',which('computeJunctions'));
for i = 1:numel(data.vecLD)
    name = fullfile(outputDir,sprintf('ref%03d.mat',i));
    d = rmfield(data.vecLD(i),{'orientations','lengths','contourLengths','curvatures','junctions'});
    d = computeContourProperties(d);
    [d,h] = getContourPropertiesStats(d);
    [~,hv] = getHorizontalVerticalStats(d);
    save(name,'d','h','hv','-v7');
end
end
