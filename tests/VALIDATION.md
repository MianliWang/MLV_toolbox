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

GNU Octave 11.3.0 on Windows with image 2.20.0, statistics 1.8.3, datatypes 1.2.3 and a Java runtime passed all six suites. The angle example and real-data comparison use the core vector code directly.

| Suite | Coverage |
|---|---|
| [Angles](test_mlv_angles.m) | Rotation sweep, 160° and 200° boundaries, oblique T, drawing order, segment reversal and short rays |
| [Junctions](test_mlv_junctions.m) | T, Y, X, Arrow, Star, ignored L and self-crossing, six merge orders, padded bounding boxes against exhaustive enumeration |
| [Statistics](test_mlv_statistics.m) | Missing values, zero lengths, bin edges, custom counts, table shapes and CSV/MAT round trips using six generated category fixtures |
| [Geometry](test_mlv_geometry.m) | Repeated vertices, integer input, aperture chords, rotations, translations, split budgets and exact quarter cuts |
| [SVG](test_mlv_svg.m) | Rotation pivots, nested transforms, coordinate lists, degenerate arcs, 72 parametric arcs and the repository's 12-contour test pattern |
| [Images](test_mlv_images.m) | Two-line PNG tracing, duplicate candidates, edge labels, density maps, branch scores, skeletons, projections and batch output shapes |

## Native MATLAB results

The [Windows](https://github.com/MianliWang/MLV_toolbox/actions/runs/52160264147/job/161291293918) and [Linux](https://github.com/MianliWang/MLV_toolbox/actions/runs/52160264157/job/161291293978) R2025b Update 7 runs each passed all 13 stages in the [native runner](https://github.com/MianliWang/MLV_toolbox/blob/cc157d377ea667f8832d0e2826860757eaeeab69/tests/run_native_validation.m). These runs used the Image Processing, Computer Vision, and Statistics and Machine Learning toolboxes. The workflow checkout had the same toolbox sources, regression tests and Live Scripts as [the tested fixes](https://github.com/MianliWang/MLV_toolbox/tree/82bb59beac1c746b7b9c1498a3c59296a3c0b0b4).

- Both operating systems reproduced the parent, isolated and full-branch counts above. The other stages cover all six test suites, fitting and predicting a synthetic linear model, splitting by a length budget, exporting an orientation figure, taper on a constant-radius branch and tracing the sample PNG.
- The Linux run also executed `getcontourfeatures_Single.mlx` and `getMedialAxis.mlx`. The former now assigns the length and orientation labels in the same order as the data and uses the correct directory case. The check reads the 29-column CSV, compares its first two groups with their underlying histograms and checks the two output PNG paths. The latter checks for a nonempty skeleton and finite flux.
- On a separate Windows R2025b Update 4 desktop, 14 of 18 stages ran successfully, including fresh geometry and statistics exports for Python. The image suite and PNG tracing lacked `imbinarize`, SAM lacked `imsegsam`, and the local subset lacked the Structured Edge model file. Those four stages were verified on hosted MATLAB with the dependencies present. The first 18 columns of the desktop comparison agree exactly with the [Octave CSV](snodgrass_comparison.csv) for all 260 rows. The largest difference in the remaining length columns was below 1.1 × 10⁻¹⁰ pixels.

### Datasets and image examples

An [extended Linux run](https://github.com/MianliWang/MLV_toolbox/actions/runs/52157865527/job/161283615103), before the final angular tie rules, recomputed 30 MAT files containing 3,017 drawings, 678,573 contours, 2,284,239 segments and 394,883 junctions. It checked finite curvature and angle extrema, length conservation and junction histogram totals. [Per-file counts](https://github.com/MianliWang/pyMLV/blob/a2024d72831bbc2e9d52d4ce5661dce8f8488110/tests/matlab_counts.csv) are available for comparison.

| Input and path | Contours | Segments | Junctions |
|---|---:|---:|---:|
| `example_LD.png` in MATLAB | 880 | 1,402 | 535 |
| `example_LD.png` in Octave | 1,275 | 1,782 | 586 |
| `example.jpg` with [Structured Edge Detection](https://github.com/MianliWang/MLV_toolbox/actions/runs/52157865527/job/161283615103) in MATLAB | 930 | 1,758 | 558 |
| `example.jpg` with [SAM](https://github.com/MianliWang/MLV_toolbox/actions/runs/52157865527/job/161283615400) in MATLAB | 524 | 897 | 288 |

For the PNG, the original and repaired MATLAB runs produced identical coordinates and contour grouping. The Octave count was stable before and after the changes, but differs from MATLAB. The Octave suite uses a JDK XML adapter and an axis-aligned line rendering fixture when the native functions are absent. Use the MATLAB runs for native XML, rasterization and CSV behavior. The [RGB Live Script](https://github.com/MianliWang/MLV_toolbox/actions/runs/52159443270/job/161288669092) also completed with 524 contours. Single-image examples test execution and output structure only.

### Numerical boundaries and Python

The [paired comparison](https://github.com/MianliWang/MLV_toolbox/actions/runs/52160264166/job/161291293872) checks 26 geometry fields and 29 statistical fields on the 260 objects. To handle roundoff at angular boundaries, both implementations treat differences within 10⁻¹²° as ties when voting for the lower histogram bin or assigning the inclusive T label at 160° and 200°. Raw angles are preserved. A [previous run](https://github.com/MianliWang/MLV_toolbox/actions/runs/52159443847/job/161288670498) shows the triggering case at drawing 27, junction 52.

A [second comparison](https://github.com/MianliWang/MLV_toolbox/actions/runs/52160821278/job/161293083890) checked all 29 statistical fields per drawing across all 30 MAT files after the boundary changes. All 3,017 drawings passed at absolute tolerance 10⁻⁸, with a maximum absolute difference of approximately 1.09 × 10⁻¹⁰. The full segment-level geometry comparison covers the 260 objects. Curvature on near-coincident vertices can fail a strict absolute comparison. The [Python validation notes](https://github.com/MianliWang/pyMLV/blob/fix/contour-geometry-validation/tests/VALIDATION.md) give per-segment errors, the relative and turn-angle checks, and the strict reproduction command. Neither cross-language agreement nor a successful demo establishes perceptual validity, accuracy on unseen images or the effect on a published experiment.
