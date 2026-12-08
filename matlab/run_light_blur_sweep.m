function run_light_blur_sweep()
%RUN_LIGHT_BLUR_SWEEP Test lighter guides on the saved high-noise inputs.

    config = experiment_config('photos');
    config.imagePaths = {fullfile(config.imageDir, 'flower.png'), ...
        fullfile(config.imageDir, 'temple.png')};
    config.noiseSDs255 = 50;
    config.timingRepeats = 1;
    config.warmup = false;
    config.diagnosticCases = [];
    config.settings.guideRadius = 2; % Five-pixel filter width.
    sweepDir = fullfile(fileparts(config.outputDir), 'photo-sweep');
    outputDir = fullfile(sweepDir, 'light-blur');
    reference = readtable(fullfile(sweepDir, 'all-scores.csv'), 'TextType', 'string');
    reference = reference(reference.NoiseSD255 == 50 & reference.BlurWidth == 5 & ...
        ismember(reference.ImageID, ["flower.png", "temple.png"]) & ...
        ismember(reference.SearchRadius, [10 14]) & ismember(reference.BlurSigma, [.6 1]) & ...
        ismember(reference.Method, ["C", "D"]), :);
    keys = {'SearchRadius', 'BlurSigma', 'ImageID', 'Seed'};
    scores = reference(:, [keys, {'Method', 'PSNRdB'}]);
    for radius = [10 14]
        baseline = reference(reference.SearchRadius == radius & ...
            reference.BlurSigma == .6 & reference.Method == "C", :);
        assert(height(baseline) == 6);
        for sigma = [.25 .35 .45 .55]
            config.settings.searchRadius = radius;
            config.settings.guideSigma = sigma;
            config.outputDir = fullfile(outputDir, sprintf('radius%d-sigma%.2f', radius, sigma));
            fprintf('\nRadius %d | Gaussian SD %.2f\n', radius, sigma);
            runFile = fullfile(config.outputDir, 'experiment.mat');
            if isfile(runFile)
                saved = load(runFile, 'results');
                results = saved.results;
            else
                results = run_experiment(config);
            end
            selected = results.scores(ismember(results.scores.Method, ["C", "D"]), ...
                {'ImageID', 'Seed', 'Method', 'PSNRdB'});
            direct = selected(selected.Method == "C", :);
            check = innerjoin(direct(:, {'ImageID', 'Seed', 'PSNRdB'}), ...
                renamevars(baseline(:, {'ImageID', 'Seed', 'PSNRdB'}), 'PSNRdB', 'SavedDirect'), ...
                'Keys', {'ImageID', 'Seed'});
            assert(height(check) == 6 && all(abs(check.PSNRdB - check.SavedDirect) < 1e-10), ...
                'Direct scores differ from the saved high-noise inputs.');
            selected.SearchRadius = repmat(radius, height(selected), 1);
            selected.BlurSigma = repmat(sigma, height(selected), 1);
            scores = [scores; selected(:, scores.Properties.VariableNames)]; %#ok<AGROW>
        end
    end

    direct = scores(scores.Method == "C", [keys, {'PSNRdB'}]);
    guided = scores(scores.Method == "D", [keys, {'PSNRdB'}]);
    pairs = innerjoin(renamevars(direct, 'PSNRdB', 'DirectDB'), ...
        renamevars(guided, 'PSNRdB', 'GuidedDB'), 'Keys', keys);
    pairs.GainDB = pairs.GuidedDB - pairs.DirectDB;
    [group, radii, sigmas] = findgroups(pairs.SearchRadius, pairs.BlurSigma);
    summary = table(radii, sigmas, splitapply(@numel, pairs.GainDB, group), ...
        splitapply(@mean, pairs.GainDB, group), splitapply(@min, pairs.GainDB, group), ...
        splitapply(@max, pairs.GainDB, group), ...
        splitapply(@(gain) nnz(gain > 1e-9), pairs.GainDB, group), ...
        'VariableNames', {'SearchRadius', 'BlurSigma', 'Pairs', 'MeanGainDB', ...
        'MinGainDB', 'MaxGainDB', 'Wins'});
    assert(height(summary) == 12 && all(summary.Pairs == 6));
    writetable(pairs, fullfile(outputDir, 'pairs.csv'));
    writetable(summary, fullfile(outputDir, 'summary.csv'));
    disp(summary);

    fig = figure('Visible', 'off', 'Color', 'w', 'Position', [50 50 780 390]);
    theme(fig, 'light');
    ax = axes(fig);
    hold(ax, 'on');
    for radius = [10 14]
        row = summary(summary.SearchRadius == radius, :);
        plot(ax, row.BlurSigma, row.MeanGainDB, '-o', 'LineWidth', 1.5, ...
            'DisplayName', sprintf('Search radius %d px', radius));
    end
    yline(ax, 0, ':', 'HandleVisibility', 'off');
    grid(ax, 'on');
    xlabel(ax, 'Blur SD (px)');
    ylabel(ax, 'Mean guided minus direct PSNR (dB)');
    title(ax, 'Noise SD 50 (0–255 scale), filter width 5 px');
    legend(ax, 'Location', 'southwest');
    basePath = fullfile(outputDir, 'light-blur-sweep');
    savefig(fig, [basePath '.fig']);
    exportgraphics(fig, [basePath '.png'], 'Resolution', 180);
    exportgraphics(fig, [basePath '.pdf'], 'ContentType', 'vector');
    close(fig);
end
