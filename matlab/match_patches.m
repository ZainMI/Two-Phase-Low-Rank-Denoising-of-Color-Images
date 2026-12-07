function [groups, referenceCoordinates] = match_patches(matchingImage, settings)
%MATCH_PATCHES Select neighbors by squared RGB distance on the matching image.
% Always include the reference. Break all other ties by row then column.

    [height, width, channels] = size(matchingImage);
    p = settings.patchSize;
    validateattributes(p, {'numeric'}, ...
        {'scalar', 'integer', 'positive', '<=', min(height, width)});
    validateattributes(settings.referenceStride, {'numeric'}, ...
        {'scalar', 'integer', 'positive', '<=', p});
    validateattributes(settings.candidateStride, {'numeric'}, ...
        {'scalar', 'integer', 'positive'});
    validateattributes(settings.searchRadius, {'numeric'}, ...
        {'scalar', 'integer', 'nonnegative'});
    validateattributes(settings.groupSize, {'numeric'}, ...
        {'scalar', 'integer', 'positive'});

    lastRow = height - p + 1;
    lastCol = width - p + 1;
    rows = unique([1:settings.referenceStride:lastRow, lastRow]);
    cols = unique([1:settings.referenceStride:lastCol, lastCol]);
    [refRow, refCol] = ndgrid(rows, cols);
    referenceCoordinates = [refRow(:), refCol(:)];
    groups = cell(size(referenceCoordinates, 1), 1);

    stride = settings.candidateStride;
    radius = floor(min(settings.searchRadius, max(lastRow, lastCol) - 1) / stride);
    offsets = stride * (-radius:radius);
    imageSize = [height, width, channels];
    for group = 1:numel(groups)
        reference = referenceCoordinates(group, :);
        rows = reference(1) + offsets;
        cols = reference(2) + offsets;
        [candidateRow, candidateCol] = ndgrid( ...
            rows(rows >= 1 & rows <= lastRow), cols(cols >= 1 & cols <= lastCol));
        coords = [candidateRow(:), candidateCol(:)];
        refIndex = find(all(coords == reference, 2), 1);
        patches = matchingImage(patch_indices(imageSize, p, coords));
        % Indexing a column image with a row of indices can return a column.
        patches = reshape(patches, p^2 * channels, size(coords, 1));
        distances = sum((patches - patches(:, refIndex)).^2, 1).';
        distances(refIndex) = -Inf;
        [~, order] = sortrows([distances, coords], [1, 2, 3]);
        groups{group} = coords(order(1:min(settings.groupSize, numel(order))), :);
    end
end
