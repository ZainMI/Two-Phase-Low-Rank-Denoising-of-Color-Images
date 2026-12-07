# Prepared RGB benchmark images

The MATLAB photograph sweep uses the three PNGs in `photos/`. The images were center-cropped and resized to 192 × 144 with Lanczos resampling before noise was added. The supplied PNGs are the reproducible inputs.

| File | Source and credit | SHA-256 |
| --- | --- | --- |
| `flower.png` | [Flower photograph by Daniel Büchele](https://www.flickr.com/photos/vultilion/6056698931/), via the [scikit-learn sample images](https://raw.githubusercontent.com/scikit-learn/scikit-learn/main/sklearn/datasets/images/README.txt), [CC BY 2.0](https://creativecommons.org/licenses/by/2.0/) | `A521237A5D6BC8AEE26142DE7E34B5FB54B829B6FF5D23CC464DDF89D524B582` |
| `portrait.png` | Grace Hopper, U.S. Navy photograph, via [Matplotlib sample data](https://matplotlib.org/3.11.1/gallery/images_contours_and_fields/image_clip_path.html) | `8500A6702D329AFA2880551B55D62D957896B0CED3BF55BF278ED43D63E6017A` |
| `temple.png` | [Temple photograph by Daniel Büchele](https://www.flickr.com/photos/danielbuechele/6061409035/), via the scikit-learn sample images, [CC BY 2.0](https://creativecommons.org/licenses/by/2.0/) | `51B5853772FB5EA9A2BC4E23CD71B39CE0F1DA1A9EEA0D11E27D564ADADB07C3` |

`clean-windows.png` and `clean-tiles.png` are prepared synthetic inputs for optional stress tests. The [experiment protocol](../../docs/EXPERIMENT_PLAN.md#matlab-photograph-sweep) describes the MATLAB grid and the output files.
