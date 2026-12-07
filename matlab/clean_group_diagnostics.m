function diagnostics = clean_group_diagnostics(cleanImage, groups, settings)
%CLEAN_GROUP_DIAGNOSTICS Evaluate saved match locations using clean patches.
% Normalize by the Frobenius norm. Zero-energy groups have zero spectra/errors.

    [height, width, channels] = size(cleanImage);
    ranks = settings.diagnosticRanks(:).';
    validateattributes(ranks, {'numeric'}, {'vector', 'integer', 'nonnegative'});
    diagnostics.ranks = ranks;
    diagnostics.normalizedSpectra = cell(numel(groups), 1);
    diagnostics.relativeErrors = zeros(numel(groups), numel(ranks));
    diagnostics.zeroEnergy = false(numel(groups), 1);

    p = settings.patchSize;
    for group = 1:numel(groups)
        patches = cleanImage(patch_indices([height, width, channels], p, groups{group}));
        patches = reshape(patches, p^2 * channels, size(groups{group}, 1));
        sigma = svd(patches);
        energy = norm(sigma);
        diagnostics.zeroEnergy(group) = energy == 0;
        if energy == 0
            diagnostics.normalizedSpectra{group} = zeros(size(sigma));
            continue;
        end
        normalized = sigma / energy;
        diagnostics.normalizedSpectra{group} = normalized;
        for rankIndex = 1:numel(ranks)
            diagnostics.relativeErrors(group, rankIndex) = ...
                norm(normalized(ranks(rankIndex)+1:end));
        end
    end
end
