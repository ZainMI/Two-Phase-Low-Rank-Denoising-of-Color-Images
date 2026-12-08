# Experiment protocol

## MATLAB photograph sweep

Run from the repository root in MATLAB:

```matlab
addpath('matlab')
run_photo_sweep
plot_photo_sweep
```

The sweep uses three prepared 192 × 144 RGB photographs (flower, portrait, temple), three additive Gaussian noise standard deviations (10, 25, 50 on the 0–255 scale), and three seeds (1, 2, 3). See the [photograph provenance](../figures/window-demo/README.md). Each image, noise SD, and seed identifies one of 27 paired cases. The MATLAB Twister generator is reset per case and every setting uses the same noise draw for the same case. Noise enters the processing pipeline unclipped. Clip all methods to [0, 1] for RGB PSNR scoring against the clean image.

| Factor | Values |
| --- | --- |
| Search radius (pixels) | 6, 10, 14 |
| Gaussian standard deviation / full filter width (pixels) | 0.6 / 5, 1 / 3, 1 / 5, 1 / 9, 1.6 / 5 |
| Fixed settings | 8 × 8 RGB patches, reference stride 4, candidate stride 2, up to 32 patches per group, shrinkage scale 0.6, uniform averaging |

Cross all 3 radii with all 5 blur settings for 405 paired setting-case evaluations. The settings isolate blur width at sigma 1 and sigma at width 5. A radius of 6 can also produce fewer than 32 eligible patches near the borders, so its effect can include smaller groups. In each paired test, direct and guided grouped SVD use the same search geometry and SVD settings. The matching image is the only difference. Global SVD, block SVD, blur alone, and the noisy input provide context. The original defaults (radius 10, sigma 1, width 5) are the reference setting. The three photographs form an exploratory benchmark since they were previously used in development. Treat the sweep as a sensitivity study and validate any setting chosen from it on new images before generalizing.

Each setting saves method-level scores, paired differences, and a MAT file under `results/photo-sweep/`. Pair every comparison by image, noise SD, and seed. Report averages by noise and setting over nine pairs and use the image-level spread to show variation. The 405 rows reuse the same 27 noisy cases and are not 405 independent replicates. The clean-group diagnostic samples the same 32 reference locations for each method and compares relative best rank-1, 2, 4, and 8 Frobenius errors. A lower error suggests more compressible groups. PSNR separately measures reconstruction quality. The settings can run in independent MATLAB workers. Since the execution used concurrent workers, the raw timings are useful for debugging only.

The plotting command combines the completed cases into `all-scores.csv`, `all-paired.csv`, and `summary.csv`. It exports a paired PSNR heatmap, per-image PSNR and rank-4 changes at the reference setting, and aligned reconstructions and close-ups at noise SD 25 and seed 1. Each is saved as PNG, PDF, SVG, and an editable MATLAB FIG. Each 40 × 40 close-up is chosen by maximum edge energy in the clean grayscale image, computed as the summed squared horizontal and vertical forward differences in the crop. This fixes crop selection independently of the denoising results. The prepared inputs are reused as stored so this MATLAB workflow requires no Python.

The paper reports the flower and temple subset. To reproduce its sweep tables and figures from the existing MATLAB runs, use `addpath('matlab'); plot_photo_sweep([], {'flower.png', 'temple.png'})`. The subset saves to `results/photo-sweep/flower-temple/` and covers 18 noisy inputs reused across 15 settings (270 paired evaluations). At the reference setting, guided matching improves 4 of 18 cases and changes mean PSNR by −0.01454 dB. The largest mean gain is +0.01753 dB at noise SD 50, radius 14, Gaussian SD 0.6, and width 5. The largest mean loss is −0.05655 dB at noise SD 50, radius 10, Gaussian SD 1.6, and width 5.

### Lighter-blur follow-up at noise SD 50

Run `addpath('matlab'); run_light_blur_sweep` after the photograph sweep. This follow-up keeps filter width at 5 pixels and reuses the six high-noise inputs from the flower and temple (seeds 1–3). It tests Gaussian SDs of 0.25, 0.35, 0.45, and 0.55 pixels at search radii 10 and 14 and includes the saved SD 0.6 and 1.0 settings for comparison. The script verifies each rerun's direct PSNR against the saved direct score for the same input and radius before summarizing guided-minus-direct PSNR.

Gaussian SD 0.45 gives the largest mean gain at both radii: +0.015 dB at radius 10 and +0.027 dB at radius 14. All six cases improve at each radius. At radius 14 the six gains range from +0.020 to +0.031 dB. Gaussian SD 0.25 is effectively tied with direct matching. This follow-up tunes the guide on the same cases used in the initial sweep.

[Summary CSV](../results/photo-sweep/light-blur/summary.csv) · [Paired scores](../results/photo-sweep/light-blur/pairs.csv) · [Figure](../results/photo-sweep/light-blur/light-blur-sweep.png) · [Editable MATLAB figure](../results/photo-sweep/light-blur/light-blur-sweep.fig)

### Larger search radii

Run `addpath('matlab'); run_larger_radius_comparison` after the lighter-blur follow-up. At noise SD 50, Gaussian SD 0.45, and width 5, it compares radii 18 and 22 with the saved radii 10 and 14 on the same six inputs. Both methods search the same radius within each comparison. Radius 22 gave the highest mean PSNR for both methods and the largest guided-minus-direct gain (+0.040 dB), compared with +0.034 dB at radius 18 and +0.027 dB at radius 14. At a two-pixel candidate stride, a reference patch far from the border has 529 candidates at radius 22 versus 225 at radius 14, including the reference itself. This comparison holds the Gaussian settings fixed.

[Summary CSV](../results/photo-sweep/light-blur/larger-radii/summary.csv) · [Paired scores](../results/photo-sweep/light-blur/larger-radii/pairs.csv)

Run `run_full_search_comparison` to extend the same comparison from radius 22 to 64 and 184. On the 192 × 144 images, radius 184 covers the entire image on the existing two-pixel candidate grid. The script checks the noisy scores against the saved radius-22 inputs. Mean whole-image PSNR for direct/guided matching was 22.828/22.868 dB at radius 22, 22.861/22.938 dB at radius 64, and 22.866/22.957 dB at full search. Guided matching beat direct matching on all six inputs at each radius. In the separate single-threaded `benchmark_search_radii` run on the flower, the median guided runtime increased from 9.37 seconds at radius 64 to 22.80 seconds at full search.

[Full-search summary](../results/photo-sweep/light-blur/larger-radii/full-search/summary.csv) · [Full-search paired scores](../results/photo-sweep/light-blur/larger-radii/full-search/pairs.csv) · [Separate timing benchmark](../results/search-radius-timing/summary.csv)

To edit a figure in MATLAB, open its FIG file, for example
`openfig('results/photo-sweep/figures/psnr-sweep.fig', 'visible')`. The FIG files
contain their plotted values and image panels. The SVGs can be edited in a
vector editor, where the photo panels remain raster images. To create new plots
from the existing data, use the CSVs or the saved MAT files. Running
`plot_photo_sweep` again reads the saved MAT files and regenerates the figures
without denoising the images again. Save manual edits under a new name before
re-exporting.

The run used MATLAB R2026b Update 3 on Windows with `-singleCompThread` per MATLAB process. Each setting resumes from its saved MAT file. To recompute with changed inputs or code, pass a new output directory to both functions.

### Reference setting results

| Noise SD (0–255) | Mean guided minus direct PSNR (dB) | Guided wins / pairs |
| ---: | ---: | ---: |
| 10 | −0.0019 | 3 / 9 |
| 25 | −0.0217 | 1 / 9 |
| 50 | −0.0300 | 0 / 9 |
| All | −0.0179 | 4 / 27 |

Each noise level averages the same three photographs and three seeds. A win means a paired gain greater than 0.000000001 dB, allowing for floating-point ties. The reference setting did not improve mean PSNR in this sample.

Across the 45 noise-by-setting cells, 12 improved mean PSNR. The largest cell mean gain was +0.0135 dB (SD 50, search radius 14, blur sigma 0.6, width 5), and all nine pairs in that cell improved. At that same noise level, radius, and width, increasing sigma to 1.6 gave the largest mean loss, −0.0625 dB, with all nine pairs worsening. The stronger blur also reduced mean clean rank-4 error by 0.00219, so more compressible clean groups did not reliably translate to better image reconstruction. These extremes describe the settings searched on the three photographs.

[PSNR sweep](../results/photo-sweep/figures/psnr-sweep.pdf) ·
[Paired PSNR and clean-group error](../results/photo-sweep/figures/anchor-pairs.pdf) ·
[Reconstructions](../results/photo-sweep/figures/reconstructions.pdf) ·
[Aligned close-ups](../results/photo-sweep/figures/detail-crops.pdf) ·
[Summary CSV](../results/photo-sweep/summary.csv)

### Boxed tower close-up

The rectangular crop of the saved temple image covers rows 11–130 and columns 9–115 (one-based, inclusive). It contains 12,840 pixels. At noise SD 25 and seed 1 (search radius 10, blur sigma 1, width 5), direct SVD scores 24.864 dB and guided SVD scores 24.876 dB over the same clipped RGB crop, a gain of 0.012 dB. The whole-image difference is −0.0006 dB. The crop is illustrative and was chosen after inspecting the reconstructions. To remake the figure and scores from the saved experiment, run `addpath('matlab'); plot_temple_tower_closeup` from the repository root.

[Tower close-up](../results/photo-sweep/temple-tower-closeup.png) ·
[Editable MATLAB figure](../results/photo-sweep/temple-tower-closeup.fig) ·
[Binary mask](../results/photo-sweep/temple-tower-box-mask.png) ·
[Regional and whole-image PSNR](../results/photo-sweep/temple-tower-box-psnr.csv)

### Dense texture comparison

Run `addpath('matlab'); run_texture_comparison` from the repository root. The inputs are [Kodak 01 and 13](https://www.r0k.us/graphics/kodak/), the existing flower photo, and the synthetic tile pattern. The Kodak photographs are additional examples outside the earlier sweep. Use a native-resolution center crop of 192 × 144 for every input to avoid resampling texture. Apply the reference denoiser settings to each clean image at noise SD 25 and 50 with seeds 1–3.

Choose one 40 × 40 region per image before adding noise. First compute the grayscale residual from a 5 × 5 box average, square it, and cap the squared residuals at their 95th percentile so isolated high-contrast edges have less influence. Take the 40 × 40 square with the largest sum of capped residuals. Hold it fixed for that image across methods, noise levels, and seeds. Compute PSNR over the clipped RGB values in the square and over the full input separately.

The driver saves the inputs, paired regional and whole-image PSNRs, the region coordinates, a summary across the three seeds, and a visual comparison at SD 50 and seed 1 in `results/texture-comparison/`. The figures are saved as PNG, PDF, SVG, and editable MATLAB FIG.

| Image | SD 25 crop / whole change (dB) | SD 50 crop / whole change (dB) |
| --- | ---: | ---: |
| Stone wall (Kodak 01) | −0.021 / −0.016 | −0.042 / −0.038 |
| Rocky stream (Kodak 13) | +0.108 / +0.053 | +0.084 / −0.002 |
| Flower | +0.012 / −0.029 | +0.028 / −0.052 |
| Synthetic tiles | +0.099 / +0.088 | +0.174 / +0.108 |

Changes are Gaussian-guided minus direct PSNR, averaged over three paired seeds. The guide improved the Kodak 13 and tile regions in all six cases per image, and the Kodak 01 region lost PSNR in all six. At SD 50, Kodak 13 gained 0.084 dB in its selected region while the whole crop was essentially tied. Dense texture alone did not predict the effect of the guide.

[Close-up comparison](../results/texture-comparison/texture-comparison.png) ·
[Editable MATLAB figure](../results/texture-comparison/texture-comparison.fig) ·
[Per-seed scores](../results/texture-comparison/texture-pairs.csv)

The paper illustrates noise SD 25 because this was the larger mean regional gain of the two tested levels for the rocky stream. Both levels remain in the quantitative comparison. To regenerate the paper's close-up figure from saved outputs, use `d = fullfile('results','texture-comparison'); a = load(fullfile(d,'experiment.mat'),'results'); p = readtable(fullfile(d,'texture-pairs.csv'),'TextType','string'); plot_texture_crops(a.results,p,25,d)` after adding `matlab` to the path.

### Which patches did the methods choose?

Run `addpath('matlab'); compare_texture_matches` after the texture experiment. It reruns only patch selection on the saved noisy inputs and checks the stored reference group's selections for each case. For each reference patch fully inside the fixed texture square, it measures the average clean RGB squared error of the selected neighbors against the clean reference. It excludes the reference itself and allows neighbors anywhere inside the original search window. It also reports shared selected locations, clean rank-4 error, and noise alignment. Noise alignment is the mean product of corresponding noise values in the reference and neighbor after dividing each by the input noise SD. Positive values indicate that the selected patches tend to repeat the reference's noise.

At noise SD 25, guided matching increased mean clean-match MSE by 10.7% for the rocky stream and 6.4% for the stone wall. Crop PSNR changed by +0.108 and −0.021 dB, respectively. The guide reduced noise alignment in all eight image-by-noise averages. Lower noise alignment alone did not guarantee better denoising, and clean-match error alone did not explain the stream's gain. The example figure uses the reference nearest each crop center and shows the first three selected neighbors at SD 25 for a representative draw.

Run `compare_crop_reconstruction_errors` to check why the SD 25 wall and stream crop errors moved in opposite directions. For each method, keep the matched coordinates and the original shrinkage cutoff fixed and rebuild once with clean pixels. The actual reconstruction error is the sum of the error with clean input and the change caused by replacing clean pixels with noisy pixels. Its MSE is the sum of the two squared terms and twice their mean product, after clipping each reconstruction. Averaged over the three draws on the 0–255 scale, the stream's clean-input term fell from 363.80 to 340.15 and the other terms together rose by 13.40. For the wall, the clean-input term fell by 3.70 and the other terms rose by 4.78. This check covers every group contributing to each crop.

[Summary](../results/texture-comparison/patch-matches/summary.csv) · [Selected patch coordinates and clean errors](../results/texture-comparison/patch-matches/selected-patches.csv) · [Example rankings](../results/texture-comparison/patch-matches/example-rankings.csv) · [Crop-error terms](../results/texture-comparison/patch-matches/crop-error-summary.csv) · [Example matches](../results/texture-comparison/patch-matches/match-examples.png)

## Methods and controls

| ID | Method | Procedure |
| --- | --- | --- |
| A | Global SVD | Low-rank approximation of each full RGB channel |
| B | Independent block SVD | Per-channel SVD on nonoverlapping spatial blocks |
| C | One-stage grouped SVD | Match on noisy RGB, denoise joint RGB patches from the noisy image |
| D | Pilot-guided grouped SVD | Match on the Gaussian guide, denoise joint RGB patches from the same noisy image |
| E | Guide alone | Score the Gaussian guide used by D |

For each case, pass the same noisy array to all methods. Apply a common output clipping policy before scoring and include a noisy-input PSNR reference under the same scoring convention. For C and D, fix patch size, reference stride, search window, candidate grid, group size, shrinkage, and aggregation. Only the matching image changes.

Start with one development case. Freeze a configuration using the development split before selecting final results. Target six evaluation images at a documented resolution, independent equal-variance RGB Gaussian noise at SD 10, 25 and 50 on the 0–255 scale, and three fixed seeds. Record the random generator and seeds. Keep the denominator and scope of averaging explicit when reporting summaries.

## Configuration to fill in before final runs

| Setting | Value to record |
| --- | --- |
| Development and evaluation image IDs | [Image manifest](../data/README.md) |
| MATLAB release, toolboxes, machine and thread settings | |
| Resolution and preprocessing | |
| Random generator and three seed values | |
| Global and block rank or shrinkage rules | |
| Patch and block sizes, edge rule, reference and candidate strides | |
| Search radius, K and tie rule | |
| Group shrinkage rule and threshold as a function of noise and matrix size | |
| Guide filter width, support and boundary rule | |
| Aggregation method, clipping policy and PSNR peak | |
| Timing warm-up and repeat count | |
| Diagnostic ranks, group sampling and zero-energy convention | |

## Outputs to save under `results/`

- One results row per image, noise SD, seed and method. Include PSNR in dB, total seconds, and seconds for guide, matching, SVD/shrinkage and reconstruction where applicable. Record how group assembly is timed. Report counts by method and noise level.
- Paired D-minus-C PSNR and time deltas using the same image, noise and seed. Summarize the distribution and show representative wins and losses if observed.
- Aligned clean, noisy and reconstructed crops at edges, textures, and flat regions. Use the same region and display scale for each method in a comparison.
- Clean-group normalized spectra and relative best rank-r approximation errors at common ranks. Form the clean matrices at the locations each method selected. Use the same reference groups for the comparison. Choose how to handle zero-energy groups before aggregating.
- A small guide-width sensitivity study. Include the no-guide case and two or three smoothing strengths with all other settings fixed. Use the development split to choose the default guide width.
- Save the configuration, image manifest, MATLAB release, and code revision used to recreate report figures or tables.

## Timing and analysis checks

- Warm up on the same machine and use repeat timings on fixed inputs. Keep I/O, noise generation, scoring, spectrum diagnostics, and figure export outside method timing. Include guide construction in D’s total and include matching, group extraction, shrinkage and overlap reconstruction where used. Report the timing procedure with the results. [MathWorks timing documentation](https://www.mathworks.com/help/matlab/ref/timeit.html)
- Define H and W for image dimensions, p for patch width, d = 3p² for joint RGB vector length, K for group size, G for reference groups and C for candidate count per group. Derive the global and block costs from decomposition sizes and call counts. For grouped methods, account for distances, the actual neighbor-selection algorithm, thin SVDs, multiplication at the retained rank, and overlap averaging. Explain the cost of the implemented guide filter.
- Check whether a spectrum change affects retained rank or reconstruction work. Report evidence for any measured runtime difference and identify which stage accounts for it. Keep the clean-group analysis outside the timed method and the operational match.
