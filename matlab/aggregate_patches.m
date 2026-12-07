function [pixelSum, weightSum] = aggregate_patches( ...
        pixelSum, weightSum, estimatedPatches, patchCoordinates, settings)
%AGGREGATE_PATCHES Add every reconstructed patch with uniform weight.

    [~, ~, channels] = size(pixelSum);
    p = settings.patchSize;
    for patch = 1:size(patchCoordinates, 1)
        row = patchCoordinates(patch, 1);
        col = patchCoordinates(patch, 2);
        rows = row:row+p-1;
        cols = col:col+p-1;
        pixelSum(rows, cols, :) = pixelSum(rows, cols, :) + ...
            reshape(estimatedPatches(:, patch), p, p, channels);
        weightSum(rows, cols) = weightSum(rows, cols) + 1;
    end
end
