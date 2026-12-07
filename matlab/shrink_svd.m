function [estimate, retainedRank, timings] = shrink_svd(matrix, settings)
%SHRINK_SVD Denoise a matrix by ordinary nuclear norm minimization.
% threshold overrides the noise-scaled cutoff when it is supplied.

    if isfield(settings, 'threshold')
        threshold = settings.threshold;
    else
        [rows, cols] = size(matrix);
        threshold = settings.thresholdScale * settings.noiseSD * ...
            (sqrt(rows) + sqrt(cols));
    end
    validateattributes(threshold, {'numeric'}, ...
        {'scalar', 'real', 'finite', 'nonnegative'});

    stage = tic;
    [left, singular, right] = svd(matrix, 'econ');
    % Passing the shorter dimension explicitly also handles 1-by-N S.
    count = min(size(matrix));
    sigma = max(diag(singular(1:count, 1:count)) - threshold, 0);
    active = sigma > 0;
    retainedRank = nnz(active);
    timings.svd = toc(stage);

    stage = tic;
    if retainedRank == 0
        estimate = zeros(size(matrix), 'like', matrix);
    else
        left = left(:, 1:count);
        right = right(:, 1:count);
        estimate = (left(:, active) .* sigma(active).') * right(:, active)';
    end
    timings.rebuild = toc(stage);
end
