function run_larger_radius_comparison()
%RUN_LARGER_RADIUS_COMPARISON Extend the high-noise, light-blur experiment.

    config = experiment_config('photos');
    config.imagePaths = {fullfile(config.imageDir, 'flower.png'), ...
        fullfile(config.imageDir, 'temple.png')};
    config.noiseSDs255 = 50;
    config.timingRepeats = 1;
    config.warmup = false;
    config.diagnosticCases = [];
    config.settings.guideRadius = 2;
    config.settings.guideSigma = .45;
    lightBlurDir = fullfile(fileparts(config.outputDir), 'photo-sweep', 'light-blur');
    outputDir = fullfile(lightBlurDir, 'larger-radii');
    pairs = readtable(fullfile(lightBlurDir, 'pairs.csv'), 'TextType', 'string');
    pairs = pairs(pairs.BlurSigma == .45, :);
    saved = load(fullfile(lightBlurDir, 'radius14-sigma0.45', 'experiment.mat'), 'results');
    baseline = saved.results.scores(saved.results.scores.Method == "Noisy", ...
        {'ImageID', 'Seed', 'PSNRdB'});
    keys = {'ImageID', 'Seed'};
    baseline = renamevars(baseline, 'PSNRdB', 'BaselineNoisyDB');

    for radius = [18 22]
        config.settings.searchRadius = radius;
        config.outputDir = fullfile(outputDir, sprintf('radius%d', radius));
        runFile = fullfile(config.outputDir, 'experiment.mat');
        if isfile(runFile)
            saved = load(runFile, 'results');
            results = saved.results;
        else
            fprintf('\nSearch radius %d px\n', radius);
            results = run_experiment(config);
        end
        scores = results.scores;
        noisy = innerjoin(scores(scores.Method == "Noisy", [keys, {'PSNRdB'}]), ...
            baseline, 'Keys', keys);
        assert(height(noisy) == 6 && all(abs(noisy.PSNRdB - noisy.BaselineNoisyDB) < 1e-10));
        direct = renamevars(scores(scores.Method == "C", [keys, {'PSNRdB'}]), 'PSNRdB', 'DirectDB');
        guided = renamevars(scores(scores.Method == "D", [keys, {'PSNRdB'}]), 'PSNRdB', 'GuidedDB');
        row = innerjoin(direct, guided, 'Keys', keys);
        row.SearchRadius = repmat(radius, height(row), 1);
        row.BlurSigma = repmat(config.settings.guideSigma, height(row), 1);
        row.GainDB = row.GuidedDB - row.DirectDB;
        pairs = [pairs; row(:, pairs.Properties.VariableNames)]; %#ok<AGROW>
    end

    [group, radii] = findgroups(pairs.SearchRadius);
    summary = table(radii, splitapply(@numel, pairs.GainDB, group), ...
        splitapply(@mean, pairs.DirectDB, group), splitapply(@mean, pairs.GuidedDB, group), ...
        splitapply(@mean, pairs.GainDB, group), splitapply(@(gain) nnz(gain > 1e-9), pairs.GainDB, group), ...
        'VariableNames', {'SearchRadius', 'Pairs', 'MeanDirectDB', 'MeanGuidedDB', 'MeanGainDB', 'GuideWins'});
    assert(height(summary) == 4 && all(summary.Pairs == 6));
    writetable(pairs, fullfile(outputDir, 'pairs.csv'));
    writetable(summary, fullfile(outputDir, 'summary.csv'));
    disp(summary);
end
