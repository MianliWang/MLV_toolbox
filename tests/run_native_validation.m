function run_native_validation()
% Run from the checkout root with worktrees under parent and rays.
% tests/VALIDATION.md identifies both revisions.
assert(~exist('OCTAVE_VERSION','builtin'));
src=fileparts(fileparts(mfilename('fullpath')));
data=fullfile(src,'dataSets','Snodgrass_Vanderwart','Snodgrass_Vanderwart.mat');
ref=tempname; old=path; restore=onCleanup(@()path(old)); %#ok<NASGU>
fprintf('MATLAB %s | %s\n',version,computer)
for name={'insertShape','imbinarize','bwdist','fitlm','xmlread','writetable'}
    disp(which(name{1}))
end
failures={};
stages={'original','isolated','test_mlv_angles','test_mlv_junctions','test_mlv_geometry','test_mlv_statistics','test_mlv_svg','test_mlv_images','test_portable_raster','test_portable_medial','test_merge_parity','test_aperture_parity','repaired','model','figures','taper','edge'};
for k=1:numel(stages)
    stage=stages{k}; t=tic;
    fprintf('MLV native: %s\n',stage);
    try
        path(old); addpath(fullfile(src,'MLVcode')); addpath(genpath(fullfile(src,'3rdParty','contour_tracing')));
        switch stage
            case 'original'
                addpath(fullfile(src,'parent','MLVcode'));
                assert(contains(which('computeJunctions'),fullfile(src,'parent')));
                r=mlv_angle_sweep(); assert(size(r,1)==181 && all(isfinite(r(:))));
                fprintf('original rotations out of tolerance %d/181, 45deg %.15g\n',nnz(abs(r(:,2)-90)>1e-7),r(46,2));
                capture_mlv_reference(data,ref);
                fprintf('parent count %d\n',numel(dir(fullfile(ref,'ref*.mat'))));
            case 'isolated'
                addpath(fullfile(src,'parent','MLVcode'));
                addpath(fullfile(src,'rays','MLVcode'));
                assert(contains(which('computeJunctionAnglesTypes'),fullfile(src,'rays')));
                r=mlv_angle_sweep(); assert(size(r,1)==181 && all(isfinite(r(:))));
                fprintf('isolated rotations out of tolerance %d/181, max error %.15g\n',nnz(abs(r(:,2)-90)>1e-7),max(abs(r(:,2)-90)));
                assert(max(abs(r(:,2)-90))<1e-7);
                counts=check_mlv_angle_only(ref);
                fprintf('isolated T total %d parent mismatches %d fixed mismatches %d nonT %d\n',sum(counts));
            case 'repaired'
                assert(contains(which('computeJunctionAnglesTypes'),fullfile(src,'MLVcode')));
                r=mlv_angle_sweep(); assert(size(r,1)==181 && all(isfinite(r(:))));
                fprintf('candidate rotations out of tolerance %d/181, max error %.15g\n',nnz(abs(r(:,2)-90)>1e-7),max(abs(r(:,2)-90)));
                assert(max(abs(r(:,2)-90))<1e-7);
                summary=validate_mlv_dataset(data,ref,'paired.csv');
                fprintf('paired results %s\n',jsonencode(summary));
            case 'model'
                d=struct; d.originalImage='generated'; d.lineMethod='synthetic'; d.imsize=[160 160]; d.numContours=12;
                d.contours=arrayfun(@(j)[5 10*j 5+j*j 10*j],1:12,'UniformOutput',false);
                d=computeContourProperties(d); d=getContourPropertiesStats(d);
                tbl=histogramToTable(d.normLengthHistograms,'len');
                tbl.y=d.contourLengths; mdl=fitlm(tbl,'y ~ len_1 + len_3 + len_5');
                scores=predictContoursByStatsModel(d,mdl);
                assert(numel(scores)==12 && all(isfinite(scores)));
                assert(max(abs(scores-predict(mdl,tbl)))<1e-8);
                [top,bottom]=splitLDbyStatsModel(d,mdl,0.5);
                assert(max(sum(top.contourLengths),sum(bottom.contourLengths))<=sum(d.contourLengths)/2+1e-9);
            case 'figures'
                v=importSVG(fullfile(src,'demos','testPatterns.svg')); v=computeContourProperties(v);
                fig=figure('Visible','off'); guard=onCleanup(@()close(fig));
                drawLinedrawingProperty(v,'orientation'); drawnow; exportgraphics(fig,'native_orientation.png'); clear guard
            case 'taper'
                b.X=(1:15)'; b.Y=ones(15,1); b.Radius=4*b.Y;
                tscore=computeMATpropertyPerBranch(b,'taper'); assert(abs(tscore(8)-1)<1e-10);
            case 'edge'
                d=traceLinedrawingFromEdgeMap(fullfile(src,'images','example_LD.png'));
                d=computeContourProperties(d);
                fprintf('Edge map %d contours %d junctions\n',d.numContours,numel(d.junctions));
                assert(d.numContours>0 && all(isfinite([d.curvatures{:}])));
            otherwise
                feval(stage);
        end
        fprintf('PASS %s %.3f s\n',stage,toc(t));
    catch ex
        failures{end+1}=stage; %#ok<AGROW>
        fprintf('FAIL %s %s\n',stage,getReport(ex,'extended','hyperlinks','off'));
    end
end
assert(isempty(failures),'Failed checks: %s',strjoin(failures,', '))
end
