# MATLAB implementation map

Open the linked MATLAB starter files below for suggested inputs, outputs, and checks. Each file contains comments for the assigned author to work from. Confirm the interfaces together before wiring up the experiment.

| Proposed file | Lead | Responsibility |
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

## Shared conventions to confirm

- Use one scale throughout. Suggested convention is double RGB with clean values in [0, 1], so a noise SD of 25 becomes 25/255. Keep the noisy input unclipped within the pipeline.
- Group coordinates are MATLAB 1-based row and column indices for patch top-left corners. Each joint RGB patch is one column of length 3p². Use the same reshape order for extraction and reconstruction.
- Define reference and candidate strides, search-window bounds, how K is handled near borders, and the aggregation weights. Verify that every pixel has positive weight. Ensure C and D use the same candidate coordinates and group-size policy.
- Record the MATLAB release and required toolboxes. Verify economy SVD behavior for both tall and wide matrices. [MathWorks SVD documentation](https://www.mathworks.com/help/matlab/ref/double.svd.html)

## Checks before the batch run

- With zero shrinkage, recover a small matrix of known entries to a tolerance appropriate for double precision. Test single-column, tall and wide groups, and a case where all singular values are removed.
- Check that independent block processing covers an image whose height and width are each a nonmultiple of the block size.
- With shrinkage disabled, extract and aggregate patches from a small rectangular RGB image and check round-trip error and positive weight at every pixel.
- Feed C and D identical matching images and verify identical neighbors and outputs to numerical tolerance. Then use a distinct guide and verify every denoised group still draws its pixel values from the original noisy array.
- Score a clean array against itself and check that PSNR is infinite. Verify that all reported timings use seconds, and that repeated runs with the same fixed input and seed reproduce the scores.
