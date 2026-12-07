# MATLAB implementation map

From the repository root in MATLAB, run the entire experiment through one entry point.

```matlab
addpath('matlab')
results = run_experiment();
```

The default uses development images in `data/dev/`. With an empty development folder it runs a labeled synthetic smoke case. For held-out data, place the prepared images in `data/test/` and run:

```matlab
results = run_experiment(experiment_config('test'));
```

Run the three bundled photographs at all three noise levels and three seeds:

```matlab
results = run_experiment(experiment_config('photos'));
```

The photo configuration loads the prepared inputs under `figures/window-demo/photos/` and writes to `results/photos/`.

For the 15-setting sensitivity experiment and MATLAB figures, use
`run_photo_sweep` followed by `plot_photo_sweep`. See the
[sweep protocol](../docs/EXPERIMENT_PLAN.md#matlab-photograph-sweep) for the
factor levels and output files. The sweep and figure export were configured for
MATLAB R2026b.

To change a setting, edit the configuration before passing it to `run_experiment`. The driver finds BMP, JPEG, PNG, and TIFF files, or accepts explicit paths in `config.imagePaths`. It writes `scores.csv`, `paired.csv`, and `experiment.mat` under the configured output directory. The MAT file includes selected outputs and clean-group diagnostics for the cases in `config.diagnosticCases`. By default these are sampled from the first case. The paired CSV includes PSNR and timing differences, the modeled Gaussian-filter operation count, and the change in mean retained rank.

| File | Lead | Responsibility |
| --- | --- | --- |
| [`run_experiment.m`](run_experiment.m) | Joint | Load a saved configuration, generate one shared noisy input per case, call A–E, and save scores, timings and image IDs. |
| [`experiment_config.m`](experiment_config.m) | Joint | Store manifests, noise levels and seeds, patch settings, shrinkage parameters, and output paths. |
| [`global_svd.m`](global_svd.m) | Zain | Process each full RGB channel with a low-rank approximation. |
| [`block_svd.m`](block_svd.m) | Zain | Process nonoverlapping blocks per channel. Define how right and bottom edge blocks are handled. |
| [`shrink_svd.m`](shrink_svd.m) | Zain | Accept a matrix and shrinkage settings. Return the estimate and, if useful for diagnostics, the retained rank. Start with MATLAB’s economy-size dense SVD. |
| [`make_guide.m`](make_guide.m) | Andrew | Filter the noisy RGB image with the agreed Gaussian width and boundary rule. |
| [`grouped_svd.m`](grouped_svd.m) | Joint | Accept the original noisy RGB image, a separate matching image, and settings. Use the same code path for C and D. Return the reconstructed image, selected patch coordinates, and stage timings. |
| [`match_patches.m`](match_patches.m) | Andrew | Select neighbors using the matching image and return their coordinates by reference patch. Define tie handling and inclusion of the reference patch. |
| [`aggregate_patches.m`](aggregate_patches.m) | Andrew | Accumulate one group’s patch estimates and weights at their original locations. The grouped driver normalizes after the final group. |
| [`clean_group_diagnostics.m`](clean_group_diagnostics.m) | Zain | Use the saved C/D groups and clean image to compute spectra and rank-r errors outside the denoising pipeline. |

## Implementation choices

- Clean inputs are RGB doubles in [0, 1]. The driver divides noise standard deviations by 255 and applies independent Gaussian noise with one shared draw per case. Clipping is applied during scoring. Image dimensions are preserved.
- Patch coordinates are 1-based top-left row and column indices. RGB patch columns follow MATLAB's column-major order. Reference coordinates include the last legal position on each axis. Matching compares squared RGB distances in a bounded grid centered on each reference. Each group includes its reference, and remaining ties resolve by row then column. Groups can be smaller near borders.
- The guide uses replicate padding and two one-dimensional Gaussian passes. The default is a five-tap filter with standard deviation 1 pixel. Grouped SVD uses uniform overlap averaging.
- Every singular value in a group uses the cutoff `thresholdScale * noiseSD * (sqrt(rows) + sqrt(cols))`. The default multiplier of 0.6 is a starting value for development tuning. Set `settings.threshold = 0` to check reconstruction without shrinkage.
- Stage timings are in seconds. The guided method includes guide construction and reuses that same guide for the blur-only result. The held-out configuration takes the median of three measurements per case.
- The A–E pipeline uses base MATLAB (R2017a or later). The defaults are starting points for development. Freeze the tested settings and document the image manifest before the final runs.

## Checks before the batch run

- With zero shrinkage, recover a small matrix of known entries to a tolerance appropriate for double precision. Test single-column, tall and wide groups, and a case where all singular values are removed.
- Check that independent block processing covers an image whose height and width are each a nonmultiple of the block size.
- With shrinkage disabled, extract and aggregate patches from a small rectangular RGB image and check round-trip error and positive weight at every pixel.
- Feed C and D identical matching images and verify identical neighbors and outputs to numerical tolerance. Then use a distinct guide and verify every denoised group still draws its pixel values from the original noisy array.
- Score a clean array against itself and check that PSNR is infinite. Verify that all reported timings use seconds, and that repeated runs with the same fixed input and seed reproduce the scores.
