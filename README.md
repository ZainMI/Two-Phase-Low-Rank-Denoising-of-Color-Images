# Pilot-Guided Low-Rank Denoising of Color Images

AM205 final project · Andrew Yuan and Zain Magdon-Ismail · Fall 2026

Does a cheap pilot image improve RGB patch matching enough to justify its cost in a grouped SVD denoiser? Compare noisy-image matching with pilot-image matching while holding the rest of the pipeline fixed.

| Start here | What it contains |
| --- | --- |
| [Zain's checklist](docs/ZAIN_CHECKLIST.md) | Owned tasks and checkpoints through submission |
| [Andrew's checklist](docs/ANDREW_CHECKLIST.md) | Guide, patch matching, reconstruction, and visual results |
| [MATLAB experiment](matlab/README.md) | How to run the experiment, file ownership, and correctness checks |
| [MATLAB photograph sweep](docs/EXPERIMENT_PLAN.md#matlab-photograph-sweep) | Paired design, noise and filter settings, figures, and reproducibility |
| [Experiment protocol](docs/EXPERIMENT_PLAN.md) | Methods A–E, reproducibility, outputs and timing |
| [Image manifest](data/README.md) | Development and evaluation split, provenance and preprocessing |
| [Reading list](docs/REFERENCES.md) | JPEG, BM3D, WNNM, SVD and the eigenvalue analogy |
| [AI-use log](docs/AI_USE_LOG.md) | Running record for the required page-zero declaration |

Start with one development image at one noise level. Get methods C and D through the same MATLAB driver, verify overlap averaging with shrinkage disabled, and record one paired result before starting the final runs.

The [team plan](AM205_Refined_Proposal_and_Team_Plan.pdf) gives the project design and lead assignments. The [course brief](projects.pdf) gives interview, report and academic-integrity requirements. Andrew and Zain author the MATLAB implementation and report.
