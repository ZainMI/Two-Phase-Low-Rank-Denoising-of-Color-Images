# Experiment protocol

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
