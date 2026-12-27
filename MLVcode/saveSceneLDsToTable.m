function [resultsTable,statsLD] = saveSceneLDsToTable(csvFileName)
% [resultsTable,statsLD] = saveSceneLDsToTable(csvFileName)
%   Writes the histogram properties of all scene line drawings to a CSV
%   file.
%
% Input:
%   csvFileName - file name for the CSV file.
%                 In Octave, datatypes' table2csv adds metadata header
%                 rows. Use csv2table to read these files back.
%
% Return:
%   resultsTable - the table that got written to the CSV file
%   statsLD - vectorized line drawings with their statistics added.
%             Also saved as statsLDs in statsLDs.mat in the working directory.

% -----------------------------------------------------
% This file is part of the Mid Level Vision Toolbox: 
% http://www.mlvtoolbox.org
%
% Copyright Dirk Bernhardt-Walther
% University of Toronto, Toronto, Ontario, Canada, 2022
%
% Contact: dirk.walther@gmail.com
%------------------------------------------------------

categories = {'beaches','cities','forests','highways','mountains','offices'};

resultsTable = table;
whichStats = {'orientation','horver','length','curvature','junctions'};
features = {'sumOrientationHistogram','sumHorVerHistogram','sumLengthHistogram',...
            'sumCurvatureHistogram','junctionTypeHistogram','junctionAngleHistogram'};
statsLDs = struct([]);

for c = 1:length(categories)
    fprintf('\n%s\n===============\n',categories{c});
    scenes = load([categories{c},'_vecLD.mat'],'vecLD');
    for l = 1:numel(scenes.vecLD)
        imageName = scenes.vecLD(l).originalImage;
        fprintf('\t%d. %s\n',l,imageName);
        [thisLD,~,~,statsNames] = getContourPropertiesStats(scenes.vecLD(l),whichStats);
        tt = table({imageName},'VariableNames',{'ImageName'});
        tt = [tt,allLDHistogramsToTable(thisLD,features,statsNames)];
        if isempty(statsLDs)
            statsLDs = thisLD;
            resultsTable = tt;
        else
            statsLDs(end+1) = thisLD;
            resultsTable = [resultsTable;tt];
        end
    end
end
statsLD = statsLDs;

if exist('OCTAVE_VERSION','builtin') && isempty(which('writetable'))
    table2csv(resultsTable,csvFileName);
else
    writetable(resultsTable,csvFileName);
end
fprintf('\nResults table written to: %s\n',csvFileName);
save('statsLDs.mat','statsLDs','-v7');
fprintf('\nStats saved in statsLDs\n');
