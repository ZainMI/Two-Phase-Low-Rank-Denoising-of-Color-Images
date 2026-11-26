# Andrew’s AM205 checklist

You lead the Gaussian guide, patch matching, overlap reconstruction, guide-strength comparison, and visual crops. Coordinate with Zain on the shared grouped SVD driver, patch conventions, and handoff of selected coordinates for the clean-group diagnostics.

## First working run · Nov. 26

- [ ] Agree with Zain on RGB vectorization, top-left patch coordinates, reference and candidate strides, search bounds, group size, and tie handling.
- [ ] Implement the Gaussian guide. Record its smoothing width, filter support, and boundary rule. Use that same guide for pilot-guided grouped SVD (D) and the guide-alone baseline (E). [`make_guide.m`](../matlab/make_guide.m)
- [ ] Implement patch matching. In method C, match on noisy RGB. In D, match on the guide. In both methods, use the selected coordinates to extract patches from the original noisy RGB image. [`match_patches.m`](../matlab/match_patches.m)
- [ ] Implement overlap accumulation and check the agreed weights with Zain. [`aggregate_patches.m`](../matlab/aggregate_patches.m)
- [ ] With Zain, agree on the configuration and wire up the shared C/D path and experiment driver. [`experiment_config.m`](../matlab/experiment_config.m), [`grouped_svd.m`](../matlab/grouped_svd.m), [`run_experiment.m`](../matlab/run_experiment.m)
- [ ] Run one development image with Zain. With shrinkage disabled, verify that reconstruction recovers the noisy input and that each pixel has positive aggregation weight, including at borders. With the same matching image supplied to C and D, verify that the selected groups and outputs agree.

## Results and interview handout · Nov. 27–29

- [ ] On the development set, compare no guide with two or three smoothing strengths. Inspect which neighbors change and look for cases where smoothing merges distinct textures. Agree on the default guide width before the held-out runs.
- [ ] Run your assigned held-out image, noise level, and seed combinations using the frozen settings. Save selected patch coordinates for Zain’s spectrum analysis and record image sources and preprocessing in the [image manifest](../data/README.md).
- [ ] Prepare aligned clean, noisy, and reconstructed crops for edges, textures, and flat regions. Use the same display scale and crop coordinates across methods. Include a case where the guide hurts if you observe one.
- [ ] Read the BM3D paper and trace what the preliminary estimate does in the second stage. Identify the connection to your guide and how your filtering and reconstruction differ. [Reading list](REFERENCES.md)
- [ ] With Zain, prepare exactly two interview pages by Nov. 29. Include both names and the date, the algorithm and mathematical choices, and one measured result with its interpretation. Print two copies.

## Interview and draft · Nov. 30–Dec. 4

- [ ] Rehearse how the guide changes patch selection, why denoising still uses the original noisy samples, and how overlap weights produce the final image. Be ready to explain what the clean-group spectra and timings show.
- [ ] Attend the scheduled 15-minute interview with Zain in MD 327. Finish the guide, grouping, reconstruction, and visual-results sections for the Dec. 4 team draft.

## Final review and submission · Dec. 5–8

- [ ] Dec. 5–6. Resolve gaps in the visual comparisons and review Zain’s numerical and complexity sections. Agree on what the results show about the guide and where it breaks down.
- [ ] Dec. 7. Verify figure labels, captions, image credits, and reproducibility from the saved configuration. Complete the page-zero declarations with Zain, including actual author contributions and AI use.
- [ ] Dec. 8. Do a joint final review and upload one PDF to Gradescope under either author’s name by **5 p.m. Eastern**.
