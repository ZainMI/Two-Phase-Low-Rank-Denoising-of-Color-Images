function compare_crop_reconstruction_errors()
%COMPARE_CROP_RECONSTRUCTION_ERRORS Hold match lists fixed and isolate input noise.

    config = experiment_config('photos');
    resultsDir = fullfile(fileparts(config.outputDir), 'texture-comparison');
    saved = load(fullfile(resultsDir, 'experiment.mat'), 'results');
    results = saved.results;
    pairs = readtable(fullfile(resultsDir, 'texture-pairs.csv'), 'TextType', 'string');
    pairs = pairs(pairs.NoiseSD255 == 25 & ismember(pairs.ImageID, ["kodim01.png", "kodim13.png"]), :);
    settings = results.config.settings;
    settings.noiseSD = 25/255;
    caseRows = cell(height(pairs), 1);
    for j = 1:height(pairs)
        row = pairs(j, :);
        source = results.paired.ImageID == row.ImageID & results.paired.NoiseSD255 == row.NoiseSD255 & ...
            results.paired.Seed == row.Seed;
        item = results.diagnostics([results.diagnostics.caseNumber] == results.paired.Case(source));
        noisy = item.images{1};
        groups = {match_patches(noisy, settings), match_patches(make_guide(noisy, settings), settings)};
        rr = row.RegionRow:row.RegionRow+39;
        cc = row.RegionColumn:row.RegionColumn+39;
        truth = item.clean(rr, cc, :);
        terms = zeros(2, 4);
        for method = 1:2
            % Keep the selected coordinates and shrinkage cutoff fixed.
            cleanEstimate = reconstruct_fixed(item.clean, groups{method}, settings);
            cleanEstimate = min(max(cleanEstimate(rr, cc, :), 0), 1);
            scored = min(max(item.images{3+method}(rr, cc, :), 0), 1);
            baselineError = cleanEstimate - truth;
            noiseResponse = scored - cleanEstimate;
            terms(method, :) = [mean((scored(:)-truth(:)).^2), mean(baselineError(:).^2), ...
                mean(noiseResponse(:).^2), 2*mean(baselineError(:).*noiseResponse(:))] * 255^2;
            assert(abs(terms(method, 1) - sum(terms(method, 2:4))) < 1e-9);
        end
        caseRows{j} = [table(repmat(row.ImageID, 2, 1), repmat(row.Seed, 2, 1), ...
            ["Direct"; "Guided"], 'VariableNames', {'ImageID','Seed','Method'}), ...
            array2table(terms, 'VariableNames', {'CropMSE','CleanInputMSE','NoiseResponseMSE','CrossTerm'})];
    end
    cases = vertcat(caseRows{:});
    summary = groupsummary(cases, {'ImageID','Method'}, 'mean', ...
        {'CropMSE','CleanInputMSE','NoiseResponseMSE','CrossTerm'});
    outputDir = fullfile(resultsDir, 'patch-matches');
    writetable(cases, fullfile(outputDir, 'crop-error-terms.csv'));
    writetable(summary, fullfile(outputDir, 'crop-error-summary.csv'));
    disp(summary);
end

function estimate = reconstruct_fixed(input, groups, settings)
    pixelSum = zeros(size(input));
    counts = zeros(size(input, 1), size(input, 2));
    for j = 1:numel(groups)
        coords = groups{j};
        patches = input(patch_indices(size(input), settings.patchSize, coords));
        restored = shrink_svd(patches, settings);
        [pixelSum, counts] = aggregate_patches(pixelSum, counts, restored, coords, settings);
    end
    estimate = pixelSum ./ counts;
end
