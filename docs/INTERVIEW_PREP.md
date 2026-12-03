# AM205 interview prep

Andrew Yuan and Zain Magdon-Ismail · Friday, December 4, 2026, at 11 a.m. · MD 327

## The project in 30 seconds

We add noise to a clean color image and try to recover the clean image. To clean up a small square of pixels, we look for other squares that show the same pattern. We test whether looking for those matches in a lightly blurred copy works better than looking in the noisy image directly. In both versions, we take the selected pixels from the original noisy image and clean them with the same singular value decomposition (SVD) routine. We compare the resulting images and how long each version takes.

## 1. Walk through one patch

A **patch** is a small square crop of the image. A **reference patch** is the crop we're trying to find matches for. A **patch group** is the reference patch and the other crops selected because they look like it.

```mermaid
flowchart TD
    noisy["Original noisy image"] --> direct["Find matches in the noisy image"]
    noisy --> blur["Make a lightly blurred copy"]
    blur --> guided["Find matches in the blurred copy"]
    direct --> extract["Take the selected patches from the original noisy image"]
    guided --> extract
    extract --> svd["Use SVD to clean each group"]
    svd --> rebuild["Put patches back and average overlaps"]
```

Imagine the reference patch crosses the left edge of a window. The patch right beside it might show only glass. A patch from a different window can be a better match if its wall-to-window edge falls in the same column inside the crop.

1. **Find matches.** Look at candidate patches in a window around the reference. For each candidate, subtract the red, green, and blue values at corresponding pixel positions, square the differences, and add them up. Pick the patches with the smallest scores. One version measures these differences in the original noisy image. The other measures them in a lightly blurred copy made with a Gaussian filter. The team plan calls that copy the *pilot*.
2. **Build the matrix.** Take all the selected patches from the original noisy image. Turn each patch into one column by listing its red, green, and blue values in a consistent order. An $8\times8$ RGB patch has $8\cdot8\cdot3=192$ values. In this example, 16 patches make a $192\times16$ matrix. Each column is a patch, and each row is the same position and color channel across patches.
3. **Clean the patches.** Use SVD to identify patterns shared across the columns. Reduce the influence of smaller components, rebuild the matrix, and reshape each column back into a color patch.
4. **Rebuild the image.** Put each estimated patch back where it came from. When several estimates cover the same pixel, combine them by averaging with the agreed weights.

For a correctness check, turn off shrinkage. The reconstructed image should agree with the noisy input up to tiny rounding errors wherever a patch covers the pixel. Check that every pixel is covered, including at the borders. Giving both matching versions the same image to search should also give the same patch selections and reconstructed output. [MATLAB implementation map](../matlab/README.md)

## 2. What Zain's SVD routine does

Write a noisy patch-group matrix as $M=U\operatorname{diag}(s_i)V^\top$. A column of $U$ is a pattern you could reshape into a color patch. The singular value $s_i$ gives that pattern's strength across the **whole group**. The entries of $V$ tell you how the pattern is used in each patch.

- **Why a few patterns might be enough.** If every clean patch were identical and nonzero, one pattern would describe the whole group. The matrix would have rank one. Real patches vary, but several crops of a similar edge may still be described well by a few patterns. A blurred matching image can make that edge easier to find through the noise. Too much blur can make different textures look alike.
- **What shrinkage does.** It makes some singular values smaller before rebuilding the matrix with the same $U$ and $V$. For example, with *soft thresholding* at 5, singular values $(100,8,2)$ become $(95,3,0)$. In general, replace $s_i$ with $\max(s_i-\tau,0)$. *Hard thresholding* drops values below the cutoff and leaves the surviving values as they are. Smaller components can contain real detail, so too much shrinkage can remove texture.
- **What to know about your implementation.** Be ready to name the rule you actually used, explain how you chose it, and say whether it changes with the noise level or matrix size. Two overlapping patches can contain the same noisy pixel. Matching also depends on the noisy image. A formula derived for independent noise in every matrix entry may need to be checked on your actual patch groups.

## 3. What we compare and how we tell whether it worked

| Method | What it tells us |
| --- | --- |
| Whole-channel SVD | How well SVD works when applied once to each full color channel |
| Independent block SVD | What we gain by using small spatial blocks without searching for similar patches |
| Grouped SVD with direct matching | How well the group-based method works when it finds matches in the noisy image |
| Grouped SVD with matching after blurring | What changes when the same group-based method finds matches in a lightly blurred copy |
| Blur alone | How the blurred copy scores as an image estimate by itself |

**Give both versions a fair comparison.** Start with a clean image $X$ and add noise to get $Y=X+\sigma Z$. Each entry of $Z$ is drawn independently from a standard normal distribution. For pixel values scaled to $[0,1]$, a noise standard deviation of 25 on the 0–255 scale means $\sigma=25/255$. Give every method the exact same noisy image for that test. Leave the input unclipped during processing and apply the same clipping rule before scoring. Choose settings on separate development images. The planned final test uses six images, noise standard deviations of 10, 25, and 50, and three random seeds, for 54 noisy inputs per method.

**Check the final images.** For each noisy input, compare the two grouped methods on PSNR and runtime. PSNR is a quality score based on average squared error from the clean image. Higher is better. Its formula is $10\log_{10}(L^2/\mathrm{MSE})$, with $L=1$ for normalized pixels and the mean squared error taken across all RGB values. Use the same crop in both outputs to see how edges, textures, and flat areas changed.

**Check whether the patch groups explain the result.** Take the locations that each method selected and look up the patches at those locations in the known clean image. For the same reference patches, ask how well the resulting groups can be described using the same number of SVD patterns. If the groups found after blurring lose less information when you keep only $r$ patterns, that supports the idea that blurring helped find better matches. PSNR tells you whether that advantage carried through to the final image.

The technical name for this group measurement is **relative best rank-$r$ error**. The Eckart–Young theorem gives it from the clean group's singular values:

$$
e_r=\frac{\sqrt{\sum_{i>r}s_i^2}}{\sqrt{\sum_i s_i^2}}.
$$

The top of the fraction measures what was left out. The bottom measures the size of the whole group. Use the same $r$ for both methods, and say how you handle an all-zero group, where the formula would divide by zero. [Experiment protocol](EXPERIMENT_PLAN.md)

## 4. Where the time goes

Both grouped methods search for neighbors, run an SVD for each group, and put the rebuilt patches back into the image. Matching after blurring also takes time to make the blurred copy. For a dense SVD, the leading cost depends on the full matrix size. Both methods use the same matrix sizes, even if one method finds groups that are better described by a few patterns. Keeping fewer patterns can save time **during reconstruction** if the implementation multiplies only the factors that survived.

For the interview, know how much time went into blurring, matching, SVD, and reconstruction. Leave file loading, adding noise, scoring, and tests using the clean image out of the method timing. [LAPACK SVD guide](https://netlib.org/lapack/lug/node53.html)

### Cost formulas if asked

$H$ and $W$ are the image height and width. $b$ is the width of a block in the independent block baseline. In the grouped methods, $G$ is the number of reference patches, $N$ is the number of candidates checked per reference, $d=3p^2$ is the number of values in a patch, $K$ is the number of selected patches per group, and $r$ is the number of components kept.

| Operation | Leading cost | How to explain it |
| --- | --- | --- |
| Whole-channel SVD | $O(3HW\min(H,W))$ | One dense SVD per color channel |
| Independent block SVD | $O(3HWb)$ | About $HW/b^2$ blocks per channel, at $O(b^3)$ per block |
| Compare patches | $O(GNd)$ | For each reference, compare $d$ values at each of $N$ candidate locations |
| Pick the closest patches | $O(GN\log N)$ if fully sorted | Sort the scores once per reference. Use the cost of your actual selection code |
| Grouped dense SVD | $O(GdK\min(d,K))$ | One dense SVD of a $d\times K$ matrix per group |
| Rebuild the group | $O(GdKr)$ | Multiply a $d\times r$ matrix by an $r\times K$ matrix for each group |
| Read and average patches | $O(GdK+HW)$ | Read and add each patch, then normalize the estimates for each pixel |
| Gaussian blur | $O(HW)$ for a fixed filter size | Do a fixed amount of work per pixel |

## 5. Give the project some context

**A short opening to practice.** Images often repeat the same edge or texture in different places. Non-local means uses that repetition to clean pixels. BM3D shows how a rough first estimate can help find the repeats. WNNM shows how to clean similar patches together with SVD. Our question is whether a simple blur helps us choose better patches when the SVD cleanup stays the same.

| Reference | What to say if asked |
| --- | --- |
| **Non-local means (Buades, Coll, and Morel, 2005)** | To estimate a pixel, look at other pixels whose surrounding neighborhoods look similar, even if they are farther away. This explains why the repeated window edge can be more useful than the glass right beside it. [Original paper](https://doi.org/10.1109/CVPR.2005.38) |
| **BM3D (Dabov et al., 2007)** | It finds matches on a first denoised image and uses that first estimate in the second pass's filter. We use a simple blur to choose locations and keep the SVD routine fixed, so we can measure what changing the matching image does by itself. [Section III, Step 2](https://webpages.tuni.fi/foi/GCF-BM3D/BM3D_TIP_2007.pdf#page=4) |
| **WNNM (Gu et al., 2014)** | It turns similar patches into matrix columns and shrinks the singular values by different amounts. This is the closest reference for Zain's SVD part. [Section 3 and Algorithm 1](https://www.cv-foundation.org/openaccess/content_cvpr_2014/papers/Gu_Weighted_Nuclear_Norm_2014_CVPR_paper.pdf#page=5) |
| **Color WNNM (Xu et al., 2017)** | It puts the red, green, and blue values of a patch into one column, as we do. Its handling of unequal noise across channels addresses a different setup from our equal-noise experiment. [Original paper](https://arxiv.org/abs/1705.09912) |

**Two comparisons to have ready.**

- **JPEG.** Baseline JPEG expresses each $8\times8$ block using fixed cosine patterns and rounds the coefficients to compress the image. Our SVD finds patterns from the selected patches and reduces the strength of some patterns to estimate a cleaner image. [Wallace’s JPEG overview](https://web.stanford.edu/class/ee398a/handouts/papers/Wallace%20-%20JPEG%20-%201992.pdf)
- **Eigenvalue algorithms.** A Hessenberg or tridiagonal reduction creates zeros while preserving eigenvalues, and those zeros let the next step do less work. Our blur changes which patches enter the SVD. A group that can be described by fewer patterns may improve image quality, while the dense SVD still works on a matrix of the same size. [LAPACK eigenvalue example](https://netlib.org/lapack/lug/node70.html) · [LAPACK SVD guide](https://netlib.org/lapack/lug/node53.html)

## What to have ready Friday

Bring **two printed copies of exactly two pages**, with both names and the date, to MD 327. The interview is 15 minutes. Both authors should be ready to explain the whole pipeline and describe what they actually did. Zain leads shrinkage, the SVD baselines, runtime measurements, and analysis of the clean patch groups. Andrew leads blurring, patch matching, and combining overlapping patches. [Course brief](../projects.pdf) · [Team plan](../AM205_Refined_Proposal_and_Team_Plan.pdf)

Practice these answers aloud. If you have a completed run, use it as an example and say what is still preliminary.

- What makes two patches similar, and what changes when you match after blurring?
- What does a singular value measure? Why might shrinking it help, and when might it erase detail?
- What would it mean if matching after blurring improved the clean-group error but barely changed PSNR?
- Which step took the most time in your run? Which costs change when you add the blur?
