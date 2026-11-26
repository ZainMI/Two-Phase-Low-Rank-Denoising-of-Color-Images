% RUN_EXPERIMENT  Starter notes for Joint.
% TODO: Write the implementation using the agreed interface.
%
% Suggested interface
%   results = run_experiment(config)
%
% Start with one development image, one noise level, and one seed.
% Supply the same noisy realization to methods A through E, and reuse
% method D's Gaussian guide when scoring method E.
% Record method, image ID, noise level, seed, PSNR, and timing in seconds.
% Keep input loading, noise generation, and scoring outside method timing.
% Save settings and selected coordinates for the planned diagnostic cases.
%
% Check that one case produces a row per method with matching case IDs.
