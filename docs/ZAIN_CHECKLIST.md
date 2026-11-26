# Zain’s AM205 checklist

The team plan assigns you the SVD/shrinkage kernel, global and block baselines, profiling, clean-group spectra, and complexity analysis. Andrew leads the guide, matching, overlap aggregation, and visual crops. Agree on the MATLAB interface with him before integrating.

## First working run · Nov. 26

- [ ] Check what is already complete outside this repo. Agree with Andrew on patch coordinates, RGB vectorization order, and the shared C/D interface.
- [ ] Implement A, per-channel global SVD. [`global_svd.m`](../matlab/global_svd.m)
- [ ] Implement B, per-channel independent block SVD. [`block_svd.m`](../matlab/block_svd.m)
- [ ] Implement shared group shrinkage for C/D. Record the rank or threshold rule and how it depends on noise and matrix dimensions. [`shrink_svd.m`](../matlab/shrink_svd.m)
- [ ] With Andrew, agree on the configuration and wire up the shared C/D path and experiment driver. [`experiment_config.m`](../matlab/experiment_config.m), [`grouped_svd.m`](../matlab/grouped_svd.m), [`run_experiment.m`](../matlab/run_experiment.m)
- [ ] Run one development image at one noise level. Check the zero-shrinkage round trip, patch coverage at borders, and that C/D agree when given the same matching image.
- [ ] Collect one paired C/D result with PSNR, total and per-stage time, and clean-group spectra. Verify that every denoising method received the same noisy array.

## Results and interview handout · Nov. 27–29

- [ ] Freeze parameters on the development set. Run your share of the six held-out images at noise SDs 10, 25, and 50, with three seeds. Check that the combined results cover all 54 realizations for each method, or document any departure from the plan.
- [ ] Build the A–E PSNR and runtime table plus paired D-minus-C differences. Include a case where the guide helps little or hurts if observed.
- [ ] Implement the clean-group diagnostics and compare C and D on normalized singular spectra and relative best rank-r error at the same ranks. Record how you handled zero-energy groups. [`clean_group_diagnostics.m`](../matlab/clean_group_diagnostics.m)
- [ ] Derive costs for A–D. Separate neighbor selection, dense SVD, rank-dependent reconstruction, and pixel aggregation. Compare the cost model with timings.
- [ ] Read Gu et al. and check the JPEG and LAPACK sources. Record which part of the method each source actually informs.
- [ ] With Andrew, prepare exactly two interview pages by Nov. 29. Include both names and the date, the algorithm and mathematical choices, and one measured result with its interpretation. Print two copies.

## Interview and draft · Nov. 30–Dec. 4

- [ ] Rehearse how a clean-group spectrum tests the hypothesis, what shrinkage does, and how overlap averaging works. Explain what a Hessenberg or tridiagonal reduction preserves and what the guide changes in C/D.
- [ ] Explain baseline costs, which operations dominate your runs, and what the evidence supports about quality and speed.
- [ ] Attend the scheduled 15-minute interview with Andrew in MD 327. Finish your quality/runtime, spectra, and complexity sections for the Dec. 4 team draft.

## Final review and submission · Dec. 5–8

- [ ] Dec. 5–6. Resolve numerical gaps and review Andrew’s sections. Confirm the JPEG discussion covers the fixed 8×8 DCT and quantization and that the prior-work discussion covers pilot-based grouping and patch-matrix denoising.
- [ ] Dec. 7. Reproduce a saved case and verify equations, timing units, table labels, citations, and the course brief’s 10-page limit and one-inch margins. Complete page zero with Heath chapter, author contributions, AI use, and other sources.
- [ ] Dec. 8. Do a joint final review and upload one PDF to Gradescope under either author’s name by **5 p.m. Eastern**.
