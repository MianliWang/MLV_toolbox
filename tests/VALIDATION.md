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

[The sweep](mlv_angle_sweep.m) rotates both vectors about a fixed point by 0° through 180° in one-degree steps. At a tolerance of 10⁻⁷ degrees the original misses 178 of 181 cases. The full branch misses zero, with a maximum absolute error of 4.27 × 10⁻¹⁴ degrees or less. These are deterministic geometric checks.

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

The recorded parent run distributed the drawings over five Octave processes with the same per-drawing computation as [capture_mlv_reference](capture_mlv_reference.m). Two candidate runs produced byte-identical CSV files. Calling `validate_mlv_dataset(data)` without a reference directory compares against bundled properties and leaves the old horizontal mass unavailable.

## Test scope and limits

GNU Octave 11.3.0 on Windows with image 2.20.0, statistics 1.8.3, datatypes 1.2.3 and a Java runtime passed all six suites. The angle example and real-data comparison use the core vector code directly.

| Suite | Coverage |
|---|---|
| [Angles](test_mlv_angles.m) | Rotation sweep, oblique T, drawing order, segment reversal and short rays |
| [Junctions](test_mlv_junctions.m) | T, Y, X, Arrow, Star, ignored L and self-crossing, six merge orders, padded bounding boxes against exhaustive enumeration |
| [Statistics](test_mlv_statistics.m) | Missing values, zero lengths, bin edges, custom counts, table shapes and CSV/MAT round trips using six generated category fixtures |
| [Geometry](test_mlv_geometry.m) | Repeated vertices, integer input, aperture chords, rotations, translations, split budgets and exact quarter cuts |
| [SVG](test_mlv_svg.m) | Rotation pivots, nested transforms, coordinate lists, degenerate arcs, 72 parametric arcs and the repository's 12-contour test pattern |
| [Images](test_mlv_images.m) | Two-line PNG tracing, duplicate candidates, edge labels, density maps, branch scores, skeletons, projections and batch output shapes |

A separate smoke test on `images/example_LD.png` returned 1,275 contours before and after the changes. The updated pipeline produced 1,782 segments, 586 junctions and finite curvatures. The count comparison alone does not imply identical traced geometry.

MATLAB R2025b's static analyzer parsed 76 source and test files with advisory findings. Native execution was unavailable because MATLAB could not contact MathWorks services (5202). Under Octave the test runner temporarily provides a JDK XML adapter and a restricted test double for integer, axis-aligned, one-pixel lines. Octave's table export uses its own metadata header. These checks do not establish parity with MATLAB's XML parser, `insertShape`, or CSV writer. The RGB models (SAM and Structured Edge Detection), trained regression models, taper smoothing, interactive plotting, live scripts and other complete datasets remain unverified. The older RGB model's path and threshold loop received static review only. No training, perceptual experiment or human-gaze validation was performed.
