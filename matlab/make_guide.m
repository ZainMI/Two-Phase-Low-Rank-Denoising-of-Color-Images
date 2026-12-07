function guide = make_guide(noisyImage, settings)
%MAKE_GUIDE Apply a separable Gaussian to each channel with replicate padding.

    sigma = settings.guideSigma;
    radius = settings.guideRadius;
    validateattributes(sigma, {'numeric'}, {'scalar', 'real', 'finite', 'nonnegative'});
    validateattributes(radius, {'numeric'}, {'scalar', 'integer', 'nonnegative'});
    if sigma == 0 || radius == 0
        guide = noisyImage;
        return;
    end

    offsets = -radius:radius;
    weights = exp(-0.5 * (offsets / sigma).^2);
    weights = weights / sum(weights);
    [height, width, channels] = size(noisyImage);
    rows = max(1, min(height, (1 - radius):(height + radius)));
    cols = max(1, min(width, (1 - radius):(width + radius)));
    guide = zeros(size(noisyImage), 'like', noisyImage);
    for channel = 1:channels
        horizontal = conv2(noisyImage(:, cols, channel), weights, 'valid');
        guide(:, :, channel) = conv2(horizontal(rows, :), weights.', 'valid');
    end
end
