function estimate = global_svd(noisyImage, settings)
%GLOBAL_SVD Soft-threshold an economy SVD of each entire color channel.

    estimate = zeros(size(noisyImage), 'like', noisyImage);
    for channel = 1:size(noisyImage, 3)
        estimate(:, :, channel) = shrink_svd(noisyImage(:, :, channel), settings);
    end
end
