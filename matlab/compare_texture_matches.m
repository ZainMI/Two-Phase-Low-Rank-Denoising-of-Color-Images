function compare_texture_matches()
%COMPARE_TEXTURE_MATCHES Score the selected neighbors on clean texture images.

    config = experiment_config('photos');
    resultsDir = fullfile(fileparts(config.outputDir), 'texture-comparison');
    saved = load(fullfile(resultsDir, 'experiment.mat'), 'results');
    results = saved.results;
    settings = results.config.settings;
    settings.diagnosticRanks = 4;
    cropScores = readtable(fullfile(resultsDir, 'texture-pairs.csv'), 'TextType', 'string');
    outputDir = fullfile(resultsDir, 'patch-matches');
    if ~isfolder(outputDir)
        mkdir(outputDir);
    end

    caseMetrics = zeros(height(cropScores), 8);
    patchRows = cell(height(cropScores), 1);
    examples = cell(2, 1);
    exampleScores = cell(2, 1);
    exampleIDs = ["kodim01.png", "kodim13.png"];
    p = settings.patchSize;
    for k = 1:height(cropScores)
        row = cropScores(k, :);
        sameCase = results.paired.ImageID == row.ImageID & ...
            results.paired.NoiseSD255 == row.NoiseSD255 & results.paired.Seed == row.Seed;
        item = results.diagnostics([results.diagnostics.caseNumber] == results.paired.Case(sameCase));
        assert(isscalar(item));
        noisy = item.images{1};
        [direct, refs] = match_patches(noisy, settings);
        guide = make_guide(noisy, settings);
        [guided, guidedRefs] = match_patches(guide, settings);
        assert(isequal(refs, guidedRefs));
        savedRef = ismember(refs, item.referenceCoordinates, 'rows');
        assert(isequal(direct(savedRef), item.directGroups) && ...
            isequal(guided(savedRef), item.guidedGroups));

        upperLeft = [row.RegionRow, row.RegionColumn];
        inCrop = all(refs >= upperLeft & refs <= upperLeft + 40 - p, 2);
        refs = refs(inCrop, :);
        direct = direct(inCrop);
        guided = guided(inCrop);
        assert(~isempty(refs) && all(cellfun(@(group) size(group, 1) > 1, direct)));
        dStats = clean_group_diagnostics(item.clean, direct, settings);
        gStats = clean_group_diagnostics(item.clean, guided, settings);
        scores = zeros(size(refs, 1), 5);
        noise = (noisy - item.clean) * 255 / row.NoiseSD255;
        selections = cell(size(refs, 1), 1);
        [~, exampleRef] = min(sum((refs - upperLeft - (40-p)/2).^2, 2));
        for j = 1:size(refs, 1)
            assert(isequal(direct{j}(1, :), refs(j, :)) && isequal(guided{j}(1, :), refs(j, :)));
            dCoords = direct{j}(2:end, :);
            gCoords = guided{j}(2:end, :);
            assert(isequal(size(dCoords), size(gCoords)));
            refIndices = patch_indices(size(item.clean), p, refs(j, :));
            dIndices = patch_indices(size(item.clean), p, dCoords);
            gIndices = patch_indices(size(item.clean), p, gCoords);
            dError = mean((255*(item.clean(dIndices) - item.clean(refIndices))).^2, 1);
            gError = mean((255*(item.clean(gIndices) - item.clean(refIndices))).^2, 1);
            dAlignment = mean(noise(dIndices) .* noise(refIndices), 1);
            gAlignment = mean(noise(gIndices) .* noise(refIndices), 1);
            scores(j, :) = [mean(dError), mean(gError), ...
                mean(ismember(gCoords, dCoords, 'rows')), mean(dAlignment), mean(gAlignment)];
            count = size(dCoords, 1);
            selections{j} = table(repmat(refs(j, 1), count, 1), repmat(refs(j, 2), count, 1), ...
                (1:count)', dCoords(:, 1), dCoords(:, 2), dError', ...
                gCoords(:, 1), gCoords(:, 2), gError', 'VariableNames', ...
                {'RefRow', 'RefColumn', 'MatchRank', 'DirectRow', 'DirectColumn', 'DirectMSE', ...
                'GuidedRow', 'GuidedColumn', 'GuidedMSE'});
            example = find(exampleIDs == row.ImageID, 1);
            if j == exampleRef && row.NoiseSD255 == 25 && row.Seed == 1 && ~isempty(example)
                examples{example} = struct('clean', item.clean, 'ref', refs(j, :), ...
                    'direct', dCoords(1:3, :), 'guided', gCoords(1:3, :));
                coords = unique([dCoords(1:3, :); gCoords(1:3, :)], 'rows', 'stable');
                [~, directRank] = ismember(coords, dCoords, 'rows');
                [~, guidedRank] = ismember(coords, gCoords, 'rows');
                idx = patch_indices(size(item.clean), p, coords);
                exampleScores{example} = table(repmat(row.ImageID, size(coords, 1), 1), ...
                    repmat(refs(j, 1), size(coords, 1), 1), repmat(refs(j, 2), size(coords, 1), 1), ...
                    coords(:, 1), coords(:, 2), directRank, guidedRank, ...
                    mean((255*(noisy(idx)-noisy(refIndices))).^2, 1)', ...
                    mean((255*(guide(idx)-guide(refIndices))).^2, 1)', ...
                    mean((255*(item.clean(idx)-item.clean(refIndices))).^2, 1)', ...
                    'VariableNames', {'ImageID','RefRow','RefColumn','MatchRow','MatchColumn', ...
                    'DirectRank','GuidedRank','DirectScore','GuidedScore','CleanMSE'});
            end
        end
        caseMetrics(k, :) = [size(refs, 1), mean(scores, 1), ...
            mean(dStats.relativeErrors), mean(gStats.relativeErrors)];
        caseColumns = {'ImageID', 'NoiseSD255', 'Seed'};
        selected = vertcat(selections{:});
        patchRows{k} = [row(ones(height(selected), 1), caseColumns), selected];
    end

    cases = [cropScores(:, {'ImageID', 'NoiseSD255', 'Seed', 'TextureGainDB'}), ...
        array2table(caseMetrics, 'VariableNames', {'ReferenceCount', 'DirectMSE', 'GuidedMSE', ...
        'SharedNeighborFraction', 'DirectNoiseAlignment', 'GuidedNoiseAlignment', ...
        'DirectRank4Error', 'GuidedRank4Error'})];
    [group, imageIDs, noiseSD] = findgroups(cases.ImageID, cases.NoiseSD255);
    directMSE = splitapply(@mean, cases.DirectMSE, group);
    guidedMSE = splitapply(@mean, cases.GuidedMSE, group);
    rankChange = cases.GuidedRank4Error - cases.DirectRank4Error;
    summary = table(imageIDs, noiseSD, splitapply(@numel, cases.Seed, group), ...
        directMSE, guidedMSE, 100*(guidedMSE./directMSE-1), ...
        100*splitapply(@mean, cases.SharedNeighborFraction, group), ...
        splitapply(@mean, cases.DirectNoiseAlignment, group), ...
        splitapply(@mean, cases.GuidedNoiseAlignment, group), ...
        splitapply(@mean, rankChange, group), splitapply(@mean, cases.TextureGainDB, group), ...
        'VariableNames', {'ImageID', 'NoiseSD255', 'Seeds', 'DirectMSE', 'GuidedMSE', ...
        'MatchMSEChangePercent', 'SharedNeighborsPercent', 'DirectNoiseAlignment', ...
        'GuidedNoiseAlignment', 'Rank4ErrorChange', 'CropPSNRChangeDB'});
    assert(height(summary) == 8 && all(summary.Seeds == 3));
    writetable(vertcat(patchRows{:}), fullfile(outputDir, 'selected-patches.csv'));
    writetable(cases, fullfile(outputDir, 'case-scores.csv'));
    writetable(summary, fullfile(outputDir, 'summary.csv'));
    writetable(vertcat(exampleScores{:}), fullfile(outputDir, 'example-rankings.csv'));
    disp(summary);
    plot_examples(examples, p, outputDir);
end

function plot_examples(examples, p, outputDir)
    fig = figure('Visible', 'off', 'Color', 'w', 'Position', [50 50 840 375]);
    theme(fig, 'light');
    ax = axes(fig, 'Position', [.015 .015 .97 .94]);
    hold(ax, 'on');
    axis(ax, 'equal', 'off');
    xlim(ax, [0 9.6]);
    ylim(ax, [-.1 3.8]);
    names = {'Stone wall', 'Rocky stream'};
    labels = {'Clean reference', {'Chosen by', 'direct matching'}, {'Chosen by', 'guided matching'}};
    rowCenters = [2.65 1.55 .45];
    for j = 1:numel(labels)
        text(ax, 0, rowCenters(j), labels{j}, 'FontSize', 11, 'FontWeight', 'bold');
    end
    for k = 1:numel(examples)
        example = examples{k};
        center = 3.85 + (k-1)*3.75;
        text(ax, center, 3.53, names{k}, 'HorizontalAlignment', 'center', ...
            'FontSize', 16, 'FontWeight', 'bold');
        show_patch(ax, example.clean, example.ref, p, center, rowCenters(1));
        for j = 1:3
            x = center + (j-2)*1.1;
            show_patch(ax, example.clean, example.direct(j, :), p, x, rowCenters(2));
            show_patch(ax, example.clean, example.guided(j, :), p, x, rowCenters(3));
        end
    end
    basePath = fullfile(outputDir, 'match-examples');
    savefig(fig, [basePath '.fig']);
    exportgraphics(fig, [basePath '.png'], 'Resolution', 180);
    exportgraphics(fig, [basePath '.pdf'], 'ContentType', 'vector');
    close(fig);
end

function show_patch(ax, values, position, p, x, y)
    rows = position(1):position(1)+p-1;
    cols = position(2):position(2)+p-1;
    pixelCenters = [-.5 .5] * (1 - 1/p);
    panel = image(ax, 'XData', x + pixelCenters, 'YData', y - pixelCenters, ...
        'CData', values(rows, cols, :));
    panel.Interpolation = 'nearest';
end
