function run_extended_validation(task)
% Run in a clean checkout. The 'edge' comparison needs the original
% revision under parent. No data or model outputs are published.
root=fileparts(fileparts(mfilename('fullpath')));
old=path; restore=onCleanup(@()path(old));
addpath(fullfile(root,'MLVcode'));
addpath(genpath(fullfile(root,'3rdParty','contour_tracing')));
fprintf('MATLAB %s | %s | %s\n',version,computer,task);
switch task
    case 'edge'
        png=fullfile(root,'images','example_LD.png');
        before=path;
        addpath(fullfile(root,'parent','MLVcode'));
        assert(contains(which('mergeLineSegments'),fullfile(root,'parent')));
        a=traceLinedrawingFromEdgeMap(png);
        path(before)
        assert(contains(which('mergeLineSegments'),fullfile(root,'MLVcode')));
        b=traceLinedrawingFromEdgeMap(png);
        fprintf('Original and repaired PNG contours %d %d, segments %d %d\n',...
            a.numContours,b.numContours,size(vertcat(a.contours{:}),1),size(vertcat(b.contours{:}),1));
        assert(isequal(a.contours,b.contours))
        disp('Identical native MATLAB edge-map coordinates and grouping')
    case 'datasets'
        files=dir(fullfile(root,'dataSets','*','*.mat'));
        assert(~isempty(files))
        total=zeros(1,4);
        for file=files'
            source=load(fullfile(file.folder,file.name),'vecLD');
            assert(isfield(source,'vecLD') && ~isempty(source.vecLD))
            sums=zeros(1,4);
            for n=1:numel(source.vecLD)
                a=source.vecLD(n);
                d=struct();
                d.imsize=a.imsize;
                d.numContours=a.numContours;
                d.contours=a.contours;
                d=computeContourProperties(d);
                [d,h]=getContourPropertiesStats(d);
                [~,hv]=getHorizontalVerticalStats(d);
                mass=sum(d.contourLengths);
                j=numel(d.junctions);
                assert(all(isfinite([d.curvatures{:},d.junctions.minAngle,d.junctions.maxAngle])))
                assert(isfinite(mass) && all(abs([cellfun(@sum,h(1:3)),sum(hv)]-mass)<1e-8*max(1,mass)))
                assert(sum(h{4})==j && sum(h{5})==j)
                sums=sums+[1,d.numContours,numel(vertcat(d.lengths{:})),j];
            end
            fprintf('Checked %s %d drawings, %d contours, %d segments, %d junctions\n',file.name,sums)
            total=total+sums;
        end
        fprintf('Total %d drawings, %d contours, %d segments, %d junctions\n',total)
    case {'StructuredEdgeDetection','SAM'}
        if strcmp(task,'StructuredEdgeDetection')
            addpath(genpath(fullfile(root,'MLVcode','edges-master')));
        else
            disp(which('imsegsam'))
            disp(ver('nnet'))
            addons=matlab.addons.installedAddons;
            disp(addons.Name)
        end
        file=fullfile(root,'images','example.jpg');
        [d,img]=traceLineDrawingFromRGB(file,task);
        assert(d.numContours>0 && numel(d.contours)==d.numContours)
        assert(isequal(d.imsize,[size(img,2),size(img,1)]))
        d=computeContourProperties(d);
        assert(all(isfinite([d.curvatures{:}])) && sum(d.contourLengths)>0)
        fprintf('%s %d contours, %d segments, %d junctions\n',task,d.numContours,numel(vertcat(d.lengths{:})),numel(d.junctions))
    otherwise
        error('Unknown test')
end
fprintf('PASS %s\n',task)
end
