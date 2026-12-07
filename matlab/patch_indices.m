function indices = patch_indices(imageSize, patchSize, coordinates)
%PATCH_INDICES One column of RGB linear indices per patch top-left coordinate.

    height = imageSize(1);
    width = imageSize(2);
    [row, col, channel] = ndgrid(0:patchSize-1, 0:patchSize-1, 0:imageSize(3)-1);
    offsets = row(:) + height * col(:) + height * width * channel(:);
    starts = coordinates(:, 1) + height * (coordinates(:, 2) - 1);
    indices = offsets + starts.';
end
