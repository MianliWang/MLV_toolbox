# Does a right-angle T stay at 90° when rotated?

A straight bar and a perpendicular stem should give angular gaps of 90°, 90° and 180°. On the [original MATLAB source](https://github.com/bwlabToronto/MLV_toolbox/tree/f12418a5e03c2f38e222fed1dffccf42b227cd29), the minimum gap drops to 0° at a 45° rotation. The [isolated patch](https://github.com/MianliWang/MLV_toolbox/commit/eae44bc2494b5b8269af86ce39c40806eca0a23d) changes the two interior-ray calculations and adds a regression test.

![Reported minimum gap versus bar angle. The original curve reaches zero at 45 and 135 degrees. The corrected line stays at 90 degrees.](angle_sweep.svg)

## Minimal example

Run from the repository root. No image, learned model or special toolbox is needed for this example.

```matlab
addpath(fullfile(pwd,'MLVcode'))
v.numContours = 2;
v.contours = {[1 1 11 11], [6 6 11 1]};
out = computeJunctions(v);
j = out.junctions;
disp(j.position)      % [6 6]
disp(sort(j.angles))  % original [0 180 180], corrected [90 90 180]
disp(j.minAngle)      % original 0, corrected 90
```

Endpoint directions already use the toolbox's counterclockwise convention. For a junction at `p` inside a bar, the outgoing ray to endpoint `q` has Cartesian components `[qx-px, py-qy]` because image y increases downward. The original calculation reverses the horizontal component of these interior rays. This changes their angular relation to the stem. The [toolbox paper](https://doi.org/10.3389/fcomp.2023.1140723) describes directed segment orientations and the minimum angle between incident segments.

[The sweep](mlv_angle_sweep.m) rotates both vectors about a fixed point by 0° through 180° in one-degree steps. At a tolerance of 10⁻⁷ degrees the original misses 178 of 181 cases. The isolated patch and the full branch both miss zero. The maximum absolute error on this sweep was 5.69 × 10⁻¹⁴ degrees or less in MATLAB R2025b and 4.27 × 10⁻¹⁴ degrees or less on the full branch in GNU Octave. These bounds apply to the synthetic sweep only.

## Check against real drawings

Both revisions recomputed all features from the same coordinates in the [260 Snodgrass and Vanderwart object drawings](../dataSets/Snodgrass_Vanderwart/Snodgrass_Vanderwart_Readme.md). The input MAT file has Git blob ID `8a68591a2ca865aa1b54283c31657789f1ff345d`. Neither run used cached angles to compute new junctions. The [per-drawing CSV](snodgrass_comparison.csv) records one row per one-based drawing index. It contains summary values only.

**Controlled check.** Freeze the original positions and segment IDs. Select only two-segment cases with both lengths above four pixels. One segment must end within 10⁻⁸ pixels of the junction. The other must pass through it within 10⁻⁸ pixels, with the projected point more than two pixels from either end. This selects 3,283 simple T geometries from 236 drawings without using a type label or reported angle. For bar and stem vectors `u` and `v`, the smaller angle is `acosd(abs(dot(u,v))/(norm(u)*norm(v)))`, clamped at 1 for roundoff. Re-scoring the frozen geometry with the isolated patch also agrees with a second calculation using `atan2d(abs(det([u;v])),abs(dot(u,v)))`.

| Check | Original | Isolated ray fix | Full branch |
|---|---:|---:|---:|
| Simple T angles outside 10⁻⁷ degrees of the geometric reference | 3,034 / 3,283 | 0 / 3,283 | 0 / 3,283 |
| Eligible drawings | 236 | 236 | 236 |

**Full branch comparison.** All 5,917 retained junctions match in count and position within 10⁻⁸ pixels. Lengths, orientations and their default histograms agree exactly across the two Octave runs. Changes outside the simple T subset describe sensitivity to the implementation. They cannot establish accuracy for ambiguous junctions or the impact on a published study.

| Quantity | Observed difference |
|---|---|
| Minimum angle | 3,669 values changed by more than 10⁻⁹ degrees in 238 drawings |
| Default minimum-angle histogram | Counts changed in 231 drawings. The 16 drawings without junctions were excluded from this count. |
| Junction type | 31 labels changed in 26 drawings. The full branch also chooses the nearer endpoint on short segments. Segment membership changed at 33 positions. |
| Curvature | 175 nonfinite values became zero at repeated vertices. Neighbouring turns skip zero-length steps. Histograms changed in 44 drawings. |
| Horizontal–vertical histogram | 2,854 horizontal segments recovered in 242 drawings, contributing 31,970.032 of 2,061,795.138 pixels of total length (1.55%). The independent check sums horizontal distances directly. |
| Empty junction histograms | The 16 empty drawings return zero rows with 5 type bins and 8 angle bins by default. |

Existing MAT files are unchanged. To compare historical analyses, retain the original code and cached fields alongside the recomputed results. On this branch, call `d = computeContourProperties(d)` followed by `d = getContourPropertiesStats(d)` for each drawing. Calling the statistics functions alone can reuse stored features.

## Reproduce the checks

All commands assume a complete checkout of this branch as the working directory. Keep reference snapshots outside the repository. Create two source worktrees once from a clone with the commit history available.

```sh
git worktree add --detach ../mlv-parent f12418a5e03c2f38e222fed1dffccf42b227cd29
git worktree add --detach ../mlv-rays eae44bc2494b5b8269af86ce39c40806eca0a23d
```

Run each of the next three blocks in a **fresh** MATLAB or Octave session, without other MLV paths. The parent version enumerates segment pairs exhaustively and can take a while.

```matlab
addpath(fullfile(pwd,'tests'),fullfile(pwd,'..','mlv-parent','MLVcode'))
data = fullfile(pwd,'dataSets','Snodgrass_Vanderwart','Snodgrass_Vanderwart.mat');
capture_mlv_reference(data,fullfile(pwd,'..','mlv-baseline'))
oldSweep = mlv_angle_sweep();
disp(nnz(abs(oldSweep(:,2)-90)>1e-7))
```

```matlab
addpath(fullfile(pwd,'tests'),fullfile(pwd,'..','mlv-rays','MLVcode'))
check_mlv_angle_only(fullfile(pwd,'..','mlv-baseline'));
```

```matlab
addpath(fullfile(pwd,'tests'),fullfile(pwd,'MLVcode'))
run_mlv_tests
data = fullfile(pwd,'dataSets','Snodgrass_Vanderwart','Snodgrass_Vanderwart.mat');
summary = validate_mlv_dataset(data,fullfile(pwd,'..','mlv-baseline'), ...
    fullfile(pwd,'..','mlv-recheck.csv'));
```

The recorded Octave parent run distributed the drawings over five Octave processes with the same per-drawing computation as [capture_mlv_reference](capture_mlv_reference.m). Two candidate runs produced byte-identical CSV files. Calling `validate_mlv_dataset(data)` without a reference directory compares against bundled properties and leaves the old horizontal mass unavailable.

## Test scope and limits

GNU Octave 11.3.0 on Windows with image 2.20.0, statistics 1.8.3, datatypes 1.2.3 and a Java runtime passed all ten suites. The angle example and real-data comparison use the core vector code directly.

| Suite | Coverage |
|---|---|
| [Angles](test_mlv_angles.m) | Rotation sweep, 160° and 200° boundaries, oblique T, drawing order, segment reversal and short rays |
| [Junctions](test_mlv_junctions.m) | T, Y, X, Arrow, Star, ignored L and self-crossing, six merge orders, padded bounding boxes against exhaustive enumeration |
| [Statistics](test_mlv_statistics.m) | Missing values, zero lengths, bin edges, custom counts, table shapes and CSV/MAT round trips using six generated category fixtures |
| [Geometry](test_mlv_geometry.m) | Repeated vertices, integer input, aperture chords, rotations, translations, split budgets and exact quarter cuts |
| [SVG](test_mlv_svg.m) | Rotation pivots, nested transforms, coordinate lists, degenerate arcs, 72 parametric arcs and the repository's 12-contour test pattern |
| [Images](test_mlv_images.m) | Two-line PNG tracing, duplicate candidates, edge labels, density maps, branch scores, skeletons, projections and batch output shapes |
| [Portable renderer](test_portable_raster.m) | One-based strokes, clipping, degenerate lines and inverse sampling |
| [Portable medial axis](test_portable_medial.m) | Parallel strokes, blank masks, distance ties and RGB input |
| [Contour merging](test_merge_parity.m) | Disconnected runs, reordered vertices, duplicate chains and threshold equality |
| [Circular aperture](test_aperture_parity.m) | Tangents, short chords, odd dimensions and paths returning from outside |

## Native MATLAB results

[Windows](https://github.com/MianliWang/MLV_toolbox/actions/runs/52247263232) and [Linux](https://github.com/MianliWang/MLV_toolbox/actions/runs/52247263226) passed all 17 stages with MATLAB R2025b Update 7, Image Processing Toolbox, Computer Vision Toolbox and Statistics and Machine Learning Toolbox. The [validation runner](https://github.com/MianliWang/MLV_toolbox/blob/a2feda4b24c8091e7cb798194e7ddb6b39e3bbe1/tests/run_native_validation.m) uses the same toolbox files, regression suites and Live Scripts as [this revision](https://github.com/MianliWang/MLV_toolbox/tree/d25f9d96f9210b09467cfd097d9836589aae00c5).

- Both hosts reproduced the original, isolated ray fix and full-branch comparisons. Other checks include synthetic model fitting and prediction, splitting by length, figure export, taper and edge tracing.
- Linux also ran `getcontourfeatures_Single.mlx` and `getMedialAxis.mlx`. The checks validate CSV column labels against the underlying histograms, two PNG outputs, nonempty skeletons and finite flux.
- Windows desktop R2025b Update 4 passed 18 of 22 local stages, including the portable suites and fresh geometry and statistics exports. The image suite and PNG tracing could not call `imbinarize`, SAM lacked `imsegsam`, and the local subset lacked the Structured Edge model file. Those stages were rerun on hosted MATLAB with their dependencies. Octave uses a JDK XML adapter and an axis-aligned rendering fixture in the legacy image suite. The portable code does not call that fixture.

### Datasets and image examples

[Native Linux validation](https://github.com/MianliWang/MLV_toolbox/actions/runs/52247263299/job/161570097094) checked finite measurements, length conservation and junction totals across all 30 MAT files. These contain 3,017 drawings, 678,573 contours, 2,284,239 segments and 394,883 junctions. See [per-file counts](https://github.com/MianliWang/pyMLV/blob/265e9bfd003666d647b4e38b59ee24db1828ff21/tests/matlab_counts.csv).

| Input | Contours | Segments | Junctions |
|---|---:|---:|---:|
| `example_LD.png` in MATLAB | 880 | 1,402 | 535 |
| `example.jpg` with [Structured Edge Detection](https://github.com/MianliWang/MLV_toolbox/actions/runs/52247263299/job/161570097094) | 954 | 1,773 | 578 |
| `example.jpg` with [SAM](https://github.com/MianliWang/MLV_toolbox/actions/runs/52247263299/job/161570096587) | 524 | 897 | 288 |

On the PNG, the parent and revised native MATLAB outputs had identical coordinates and grouping. Deduplication can change tracing results on other images. On Structured Edge Detection, [the earlier revision](https://github.com/MianliWang/MLV_toolbox/actions/runs/52246030051/job/161566196379) gave 930 contours. A rejected duplicate can no longer eliminate a remaining candidate. The revised function prioritizes longer contours, then later input indices, and separates disconnected runs. It rebuilds geometry using the standard drawing metadata and discards cached measurements. The [RGB Live Script](https://github.com/MianliWang/MLV_toolbox/actions/runs/52247263352) returned 524 contours. These image examples check execution and structure only.

Octave traced the PNG differently, producing 1,292 contours, 1,799 segments and 594 junctions. The earlier Octave merge retained 1,275 contours. For this integer grid, two vertex sets lie strictly less than one pixel apart in both directions only if their unique coordinates agree. An [independent check](check_edge_survivors.m) fitted the 1,421 input chains, grouped their exact vertex sets and verified one survivor per group, including the chosen direction and original order. It found 1,292 groups. This check is specific to integer-pixel inputs.

```matlab
% In GNU Octave, load the image package first with pkg load image
addpath('MLVcode','tests')
addpath(genpath(fullfile('3rdParty','contour_tracing')))
png = fullfile('images','example_LD.png');
check_edge_survivors(png,traceLinedrawingFromEdgeMap(png))
```

### Rendering and medial axes

For base MATLAB, run this from the repository root. One-based coordinates refer to pixel centers. Line width is one pixel, with black strokes on a white background.

```matlab
addpath(fullfile(pwd,'MLVcode'))
a = load(fullfile('dataSets','Snodgrass_Vanderwart','Snodgrass_Vanderwart.mat'),'vecLD');
rgb = renderLinedrawing(a.vecLD(57),[],[],1,[0 0 0],'portable');
mat = computeMAT(rgb,[],'portable');
assert(nnz(mat.skeleton)==11482)
```

The mode applies directional thinning, a separable Euclidean distance transform and eight-connected area opening without toolboxes. Branch scoring can still require toolboxes. For the native path, omit the mode argument. A blank white drawing yields an infinite distance map with zero flux and an empty skeleton.

The [paired run](https://github.com/MianliWang/MLV_toolbox/actions/runs/52247263310) compared native MATLAB against [Python in portable mode](https://github.com/MianliWang/pyMLV/blob/265e9bfd003666d647b4e38b59ee24db1828ff21/tests/VALIDATION.md#rendering-and-medial-axes) using fresh renders from the source vectors. The [per-file results](https://github.com/MianliWang/pyMLV/blob/265e9bfd003666d647b4e38b59ee24db1828ff21/tests/pixel_results.csv) record 1,992,949,510 original-size raster pixels across 3,017 drawings with zero differences. At a 96-pixel long side, all 21,151,872 pixels agreed in the raster, thinned boundary, single-precision distance map and skeleton. Maximum absolute flux error was below 2.85 × 10⁻¹⁴. [Another run](https://github.com/MianliWang/MLV_toolbox/actions/runs/52246498099) checked original-size skeletons and distance maps on five drawings, one per dataset. All five matched. These results cover binary strokes and the default 0.3 flux threshold. They do not establish pixel agreement for all original-size skeletons, branch scores, arbitrary strokes or antialiased figures.

The [randomized check](check_native_raster.m) also passed 1,000 line cases against `insertShape`. Run it with `addpath('MLVcode','tests'); check_native_raster()` and Computer Vision Toolbox. A previous diagnostic found eight corner clips where the second intersection used a rounded endpoint. The corrected version intersects with the original line.

### Numerical boundaries and Python

[Geometry](https://github.com/MianliWang/MLV_toolbox/actions/runs/52247263332) and [statistics](https://github.com/MianliWang/MLV_toolbox/actions/runs/52247263212) now cover the same 3,017 drawings. All 26 geometry fields and 29 statistical fields passed with absolute tolerance 10⁻⁸ and zero relative tolerance. Positions, junction memberships, types, contour group sizes and merged coordinates matched exactly. The largest absolute curvature difference across all 2,284,239 segments was below 1.28 × 10⁻¹³. Short positive steps remain in the data. Below 2⁻¹⁶ pixels, the code computes turns from scaled determinant and dot products. The earlier exception for large curvature has been removed from the Python comparator.

Both versions use a tie tolerance of 10⁻¹²° for histogram boundaries and the inclusive T limits of 160° and 200°. The raw angles remain available. A [previous comparison](https://github.com/MianliWang/MLV_toolbox/actions/runs/52159443847/job/161288670498) illustrates the boundary case at drawing 27, junction 52. Agreement between implementations does not establish perceptual validity or the effect on a published study.
