function [estimate, groups, timings, referenceCoordinates, retainedRanks] = ...
        grouped_svd(noisyImage, matchingImage, settings)
%GROUPED_SVD Match on matchingImage and denoise patches from noisyImage.

    if ~isequal(size(noisyImage), size(matchingImage))
        error('grouped_svd:ImageSize', 'The two images must have the same size.');
    end
    total = tic;
    stage = tic;
    [groups, referenceCoordinates] = match_patches(matchingImage, settings);
    timings.matching = toc(stage);
    timings.assembly = 0;
    timings.svd = 0;
    timings.rebuild = 0;
    timings.aggregation = 0;
    [height, width, channels] = size(noisyImage);
    imageSize = [height, width, channels];
    pixelSum = zeros(imageSize, 'like', noisyImage);
    weightSum = zeros(height, width);
    retainedRanks = zeros(numel(groups), 1);
    p = settings.patchSize;

    for group = 1:numel(groups)
        stage = tic;
        patches = noisyImage(patch_indices(imageSize, p, groups{group}));
        patches = reshape(patches, p^2 * channels, size(groups{group}, 1));
        timings.assembly = timings.assembly + toc(stage);

        [restored, retainedRanks(group), shrinkTimings] = shrink_svd(patches, settings);
        timings.svd = timings.svd + shrinkTimings.svd;
        timings.rebuild = timings.rebuild + shrinkTimings.rebuild;

        stage = tic;
        [pixelSum, weightSum] = aggregate_patches( ...
            pixelSum, weightSum, restored, groups{group}, settings);
        timings.aggregation = timings.aggregation + toc(stage);
    end

    stage = tic;
    if any(weightSum(:) == 0)
        error('grouped_svd:Coverage', 'The reference grid did not cover every pixel.');
    end
    estimate = pixelSum ./ weightSum;
    timings.aggregation = timings.aggregation + toc(stage);
    timings.total = toc(total);
end
