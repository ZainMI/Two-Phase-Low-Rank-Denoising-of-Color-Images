# AM205 interview prep

Andrew Yuan and Zain Magdon-Ismail · Friday, December 4, 2026, at 11 a.m. · MD 327

**Research question.** Does a cheap Gaussian pilot improve patch matching enough to justify its cost in a grouped SVD denoiser? The interview checks your understanding of the project. Be ready to explain the design, what you have done so far, and how you will evaluate it. Label provisional choices and any preliminary results clearly.

## 1. What the algorithm does

```mermaid
flowchart TD
    Y["Same noisy RGB image"] --> C["C: Match on noisy RGB"]
    Y --> G["Gaussian pilot"]
    G --> D["D: Match on the pilot"]
    G --> E["E: Score the pilot alone"]
    C --> P["Extract patches at the selected coordinates"]
    D --> P
    Y -->|"Original noisy pixel values"| P
    P --> S["Stack RGB patches as columns and shrink singular values"]
    S --> R["Put patches back and average overlaps"]
```

Start with a clean RGB image $X$ and generate $Y=X+\sigma Z$, where the entries of $Z$ are independent standard normals. On a $[0,1]$ image scale, noise SD 25 means $\sigma=25/255$. Feed the same realization to all methods, leave it unclipped during processing, and apply the common clipping policy before scoring.

For each reference patch, look for similar $p\times p$ RGB patches in a search window. Squared Euclidean matching sums squared differences over corresponding pixels and all three channels. **C measures distances on $Y$. D measures them on the Gaussian pilot.** Both use the selected coordinates to extract pixel values from $Y$. Each patch becomes one MATLAB column of length $d=3p^2$. A group with $K$ patches gives a $d\times K$ matrix. For example, $p=8$ and $K=16$ yield a $192\times16$ matrix. These sizes are illustrative.

After shrinkage, reshape each column to $p\times p\times3$, put it at its original coordinates, and average estimates covering each pixel. With shrinkage disabled, the result should recover $Y$ to roundoff wherever the total weight is positive. Check coverage at the borders. Give C and D the same matching image and verify that their selected coordinates and outputs agree. [MATLAB implementation map](../matlab/README.md)

## 2. Why low rank helps and what shrinkage does

If every clean patch were the same nonzero vector $x$, the clean matrix would be $x\mathbf1^\top$, which has rank one. Real groups can share an edge or repeated texture with small variations, so a few singular components may capture much of the clean structure. The guide can suppress noise in distances. It can also blur features that distinguish patches, motivating the guide-width study.

Write the thin SVD of a noisy group as $M=U\operatorname{diag}(s_i)V^\top$. Each $u_i$ is a pattern in patch space, and $s_i v_i$ describes how strongly it appears across the group. Soft thresholding replaces $s_i$ with $\max(s_i-\tau,0)$ and reconstructs using the same singular vectors. Hard thresholding keeps surviving values at their original magnitudes. Too much shrinkage can erase detail and too little can leave noise.

Know the rule your team uses, how it depends on noise SD and matrix dimensions, and how you chose its parameters. Overlapping patches can reuse noisy pixels, and matching itself depends on the noise. These effects matter if your threshold is motivated by a model with independent noise entries in the patch matrix.

## 3. What each comparison tells you

| Method | Procedure | Question |
| --- | --- | --- |
| A | Global SVD on each RGB channel | How far does a whole-channel low-rank model get? |
| B | Independent block SVD per channel | How much does local processing help without patch grouping? |
| C | Grouped SVD with noisy-image matching | How does the shared denoiser perform without the pilot? |
| D | Grouped SVD with pilot-image matching | What changes in quality and time when the pilot selects matches? |
| E | Gaussian pilot alone | What does grouped SVD add beyond smoothing? |

**Quality.** PSNR is $10\log_{10}(L^2/\mathrm{MSE})$, with $L=1$ on the normalized scale and MSE averaged over RGB entries. For each image, noise level, and seed, measure $\mathrm{PSNR}_D-\mathrm{PSNR}_C$ and $t_D-t_C$. The plan calls for six held-out images, noise SDs of 10, 25 and 50 on the 0–255 scale, and three seeds, for 54 paired cases. Choose parameters on separate development images. Aligned crops help identify changes in edges, textures, and flat regions.

**Mechanism.** For the same reference locations, rebuild C and D groups from the clean image using the coordinates selected by each method. The relative best rank-$r$ Frobenius error follows from the Eckart–Young theorem:

$$
e_r=\frac{\sqrt{\sum_{i>r}s_i^2}}{\sqrt{\sum_i s_i^2}}.
$$

Smaller $e_r$ for D means its clean groups are more compressible at that rank. Compare common ranks and specify a convention for zero-energy groups, for which this ratio is undefined. Clean images supply ground truth for diagnostics and scoring. A reduction in clean-group error and a change in PSNR answer different questions. [Experiment protocol](EXPERIMENT_PLAN.md)

## 4. Complexity and timing

Let $H,W$ be image dimensions, $b$ the baseline block width, $G$ the reference count, $N$ the candidate count per reference, and $r$ the retained rank.

| Operation | Leading cost | Derivation |
| --- | --- | --- |
| Global SVD | $O(3HW\min(H,W))$ | Three dense $H\times W$ decompositions |
| Independent block SVD | $O(3HWb)$ | Roughly $HW/b^2$ blocks per channel, at $O(b^3)$ each |
| Patch distances | $O(GNd)$ | $N$ distances of length $d$ per reference |
| Neighbor selection | $O(GN\log N)$ if fully sorted | Use the cost of the selection algorithm actually implemented |
| Grouped dense SVD | $O(GdK\min(d,K))$ | One dense $d\times K$ decomposition per reference |
| Group reconstruction | $O(GdKr)$ | Multiply $d\times r$ and $r\times K$ factors |
| Assembly and overlap averaging | $O(GdK+HW)$ | Read and accumulate patches, then normalize the image |
| Gaussian pilot | $O(HW)$ at fixed support | Fixed filtering work per pixel |

The dense SVD runs before thresholding and still decomposes a matrix of the same size. A lower retained rank can reduce reconstruction work if only those components are multiplied. D also pays for the guide. Use stage timings to explain measured differences. Keep I/O, noise generation, scoring, and clean diagnostics outside the method timing. [LAPACK SVD guide](https://netlib.org/lapack/lug/node53.html)

## 5. Related methods and the eigenvalue analogy

- **Hessenberg or tridiagonal reduction.** Orthogonal similarity $Q^\top A Q$ preserves eigenvalues and creates an exact zero pattern in exact arithmetic. The pilot changes the patches entering the matrix and may change its spectrum. The shared idea is that a first stage may expose structure useful downstream. Dense SVD has its own singular-value-preserving bidiagonal reduction. [LAPACK eigenvalue example](https://netlib.org/lapack/lug/node70.html) · [LAPACK SVD guide](https://netlib.org/lapack/lug/node53.html)
- **JPEG.** Baseline lossy JPEG uses a fixed $8\times8$ DCT and quantizes coefficients to compress the image. The grouped denoiser learns directions from each patch matrix and shrinks its singular values to estimate a clean image. [Wallace’s JPEG overview](https://web.stanford.edu/class/ee398a/handouts/papers/Wallace%20-%20JPEG%20-%201992.pdf)
- **BM3D and WNNM.** BM3D's second stage matches on a basic estimate and uses it to inform collaborative Wiener filtering. WNNM exploits patch self-similarity via low-rank matrices and weights their singular values. The project isolates the effect of using a Gaussian pilot in the shared SVD pipeline. [Dabov et al.](https://webpages.tuni.fi/foi/GCF-BM3D/BM3D_TIP_2007.pdf) · [Gu et al.](https://www.cv-foundation.org/openaccess/content_cvpr_2014/html/Gu_Weighted_Nuclear_Norm_2014_CVPR_paper.html)

## What to have ready Friday

Bring two printed copies of exactly two pages, with both names and the date, to MD 327. The 15-minute interview checks both authors' understanding. Zain leads shrinkage, baselines, profiling, clean-group spectra, and complexity. Andrew leads the guide, matching, and aggregation. Each author should be able to explain the entire pipeline and describe their actual contributions. [Course brief](../projects.pdf) · [Team plan](../AM205_Refined_Proposal_and_Team_Plan.pdf)

Know what each setting controls and which values you have chosen so far. Practice explaining the paired comparison aloud. What changes between C and D? Why might the pilot help or hurt? How would clean-group rank error, PSNR, and stage timings help you interpret the outcome? If you have a completed run, use it as an example.
