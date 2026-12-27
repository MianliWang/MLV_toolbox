function histTable = histogramToTable(histogram,shortName,bins)
% histTable = histogramToTable(histogram,shortName,bins)
%   Converts histogram into a table with variable names constructed from
%   shortName and, if porvided, bins.
%
% Input:
%   histogram: a N x M array containing N histograms with M bins each.
%   shortName: a string with a short name taht is use to create variable
%              names for the table. E.g.: 'ori' for orientation.
%   bins: the names of thei histogram bins. Can be a numerical array or a
%   cell arrray of strings. If bins is provided, the variable names are
%   constructed as shortName_bin. If bin is omitted or empty, variable
%   names are constructed as shortName_1, shortName_2, ...
%
% Output:
%   histTable: The histogram converted into a table of size N x M.

% -----------------------------------------------------
% This file is part of the Mid Level Vision Toolbox: 
% http://www.mlvtoolbox.org
%
% Copyright Dirk Bernhardt-Walther
% University of Toronto, Toronto, Ontario, Canada, 2022
%
% Contact: dirk.walther@gmail.com
%------------------------------------------------------

if nargin < 3
    bins = [];
end

numVar = size(histogram,2);
varNames = cell(1,numVar);
if ischar(bins) || isstring(bins)
    bins = cellstr(bins);
end
if ~isempty(bins) && numel(bins) ~= numVar
    error('MLV:InvalidBinCount','Expected one bin name per histogram column.');
end

for v = 1:numVar
    if isempty(bins)
        varNames{v} = sprintf('%s_%d',shortName,v);
    elseif isnumeric(bins)
        varNames{v} = sprintf('%s_%g',shortName,bins(v));
    elseif iscell(bins)
        varNames{v} = sprintf('%s_%s',shortName,bins{v});
    else
        error('MLV:InvalidBinNames','Unsupported bin names of type %s.',class(bins));
    end
end

histTable = array2table(histogram,'VariableNames',varNames);
