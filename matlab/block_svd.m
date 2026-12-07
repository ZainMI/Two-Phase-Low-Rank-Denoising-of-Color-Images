function estimate = block_svd(noisyImage, settings)
%BLOCK_SVD Denoise independent blocks in each channel, including partial blocks.

    [height, width, channels] = size(noisyImage);
    blockSize = settings.blockSize;
    validateattributes(blockSize, {'numeric'}, {'scalar', 'integer', 'positive'});
    estimate = zeros(size(noisyImage), 'like', noisyImage);
    for channel = 1:channels
        for row = 1:blockSize:height
            rows = row:min(row + blockSize - 1, height);
            for col = 1:blockSize:width
                cols = col:min(col + blockSize - 1, width);
                estimate(rows, cols, channel) = ...
                    shrink_svd(noisyImage(rows, cols, channel), settings);
            end
        end
    end
end
