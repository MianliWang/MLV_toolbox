function run_mlv_tests()
% Run from the project root with addpath(fullfile(pwd,'tests')); run_mlv_tests
root = fileparts(fileparts(mfilename('fullpath')));
old = path;
temp = tempname;
mkdir(temp);
restore = onCleanup(@() finishTests(old,temp)); %#ok<NASGU>
addpath(fullfile(root,'MLVcode'),fullfile(root,'tests'));
addpath(genpath(fullfile(root,'3rdParty','contour_tracing')));
if exist('OCTAVE_VERSION','builtin')
    pkg load image
    pkg load statistics
    pkg load datatypes
    if isempty(which('xmlread'))
        copyFixture(fullfile(root,'tests','fixtures','xmlread.txt'),fullfile(temp,'xmlread.m'));
        fprintf('SVG parser for tests: JDK DOM adapter.\n');
    end
    if isempty(which('insertShape'))
        copyFixture(fullfile(root,'tests','fixtures','axis_lines.txt'),fullfile(temp,'insertShape.m'));
        fprintf('Line rendering in tests: axis-aligned test double.\n');
    end
    addpath(temp);
end
checks = {@test_mlv_angles,@test_mlv_junctions,@test_mlv_statistics,...
          @test_mlv_geometry,@test_mlv_svg,@test_mlv_images,...
          @test_portable_raster,@test_portable_medial,...
          @test_merge_parity,@test_aperture_parity};
for k = 1:numel(checks)
    tic;
    checks{k}();
    fprintf('PASS %s (%.2f s)\n',func2str(checks{k}),toc);
end
end

function finishTests(old,temp)
path(old);
rmdir(temp,'s');
end

function copyFixture(src,dest)
fid = fopen(dest,'w');
assert(fid~=-1);
cleanup = onCleanup(@() fclose(fid)); %#ok<NASGU>
fprintf(fid,'%s',fileread(src));
end
