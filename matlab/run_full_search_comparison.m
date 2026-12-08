function run_full_search_comparison(radius, imageID)
%RUN_FULL_SEARCH_COMPARISON Compare larger search radii at noise SD 50.
% With no arguments, run or reuse all cases and write the combined results.
% Pass one radius and image file name to run only that part of the comparison.

    config = experiment_config('photos');
    config.noiseSDs255 = 50;
    config.timingRepeats = 1;
    config.warmup = false;
    config.diagnosticCases = [];
    config.settings.guideSigma = .45;
    config.settings.guideRadius = 2;
    sourceDir = fullfile(fileparts(config.outputDir), 'photo-sweep', 'light-blur', 'larger-radii');
    outputDir = fullfile(sourceDir, 'full-search');
    if nargin == 2
        run_case(config, outputDir, radius, imageID);
        return;
    end

    pairs = readtable(fullfile(sourceDir, 'pairs.csv'), 'TextType', 'string');
    pairs = pairs(pairs.SearchRadius == 22, :);
    saved = load(fullfile(sourceDir, 'radius22', 'experiment.mat'), 'results');
    keys = {'ImageID', 'Seed'};
    baseline = saved.results.scores(saved.results.scores.Method == "Noisy", [keys, {'PSNRdB'}]);
    baseline = renamevars(baseline, 'PSNRdB', 'BaselineNoisyDB');
    for radius = [64 184]
        for imageID = ["flower.png", "temple.png"]
            results = run_case(config, outputDir, radius, imageID);
            scores = results.scores;
            noisy = innerjoin(scores(scores.Method == "Noisy", [keys, {'PSNRdB'}]), ...
                baseline, 'Keys', keys);
            assert(height(noisy) == 3 && all(abs(noisy.PSNRdB - noisy.BaselineNoisyDB) < 1e-10), ...
                'Expected the same noisy inputs used at radius 22.');
            direct = renamevars(scores(scores.Method == "C", [keys, {'PSNRdB'}]), 'PSNRdB', 'DirectDB');
            guided = renamevars(scores(scores.Method == "D", [keys, {'PSNRdB'}]), 'PSNRdB', 'GuidedDB');
            row = innerjoin(direct, guided, 'Keys', keys);
            row.SearchRadius = repmat(radius, height(row), 1);
            row.BlurSigma = repmat(config.settings.guideSigma, height(row), 1);
            row.GainDB = row.GuidedDB - row.DirectDB;
            pairs = [pairs; row(:, pairs.Properties.VariableNames)]; %#ok<AGROW>
        end
    end

    [group, radii] = findgroups(pairs.SearchRadius);
    summary = table(radii, splitapply(@numel, pairs.GainDB, group), ...
        splitapply(@mean, pairs.DirectDB, group), splitapply(@mean, pairs.GuidedDB, group), ...
        splitapply(@mean, pairs.GainDB, group), splitapply(@(gain) nnz(gain > 1e-9), pairs.GainDB, group), ...
        'VariableNames', {'SearchRadius', 'Pairs', 'MeanDirectDB', 'MeanGuidedDB', 'MeanGainDB', 'GuideWins'});
    assert(height(summary) == 3 && all(summary.Pairs == 6));
    writetable(pairs, fullfile(outputDir, 'pairs.csv'));
    writetable(summary, fullfile(outputDir, 'summary.csv'));
    disp(summary);
end

function results = run_case(config, outputDir, radius, imageID)
    assert(ismember(radius, [64 184]) && ismember(string(imageID), ["flower.png", "temple.png"]));
    config.imagePaths = {fullfile(config.imageDir, char(imageID))};
    config.settings.searchRadius = radius;
    config.outputDir = fullfile(outputDir, sprintf('radius%d-%s', radius, erase(char(imageID), '.png')));
    runFile = fullfile(config.outputDir, 'experiment.mat');
    if isfile(runFile)
        saved = load(runFile, 'results');
        results = saved.results;
    else
        results = run_experiment(config);
    end
end
