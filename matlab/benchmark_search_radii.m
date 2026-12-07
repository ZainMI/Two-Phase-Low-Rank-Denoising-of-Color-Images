function benchmark_search_radii()
%BENCHMARK_SEARCH_RADII Time guided denoising as its patch search widens.

    config = experiment_config('photos');
    clean = double(imread(fullfile(config.imageDir, 'flower.png'))) / 255;
    settings = config.settings;
    settings.guideSigma = .45;
    settings.noiseSD = 50/255;
    rngState = rng;
    restoreRng = onCleanup(@() rng(rngState)); %#ok<NASGU>
    rng(1, 'twister');
    noisy = clean + settings.noiseSD * randn(size(clean));
    [height, width, ~] = size(clean);
    lastTopLeft = [height, width] - settings.patchSize + 1;
    radii = [22; 64; max(lastTopLeft)-1];
    repeatCount = 3;
    measurements = zeros(numel(radii)*repeatCount, 5);
    candidateCounts = zeros(numel(radii), 2);

    settings.searchRadius = radii(1);
    grouped_svd(noisy, make_guide(noisy, settings), settings); % Warm up MATLAB.
    for k = 1:numel(radii)
        settings.searchRadius = radii(k);
        for repeat = 1:repeatCount
            start = tic;
            guide = make_guide(noisy, settings);
            [~, ~, timings, refs] = grouped_svd(noisy, guide, settings);
            elapsed = toc(start);
            measurements((k-1)*repeatCount+repeat, :) = ...
                [radii(k), repeat, elapsed, timings.matching, timings.svd];
            fprintf('Radius %d, run %d: %.2f s total, %.2f s matching.\n', ...
                radii(k), repeat, elapsed, timings.matching);
        end
        stride = settings.candidateStride;
        steps = floor(radii(k)/stride);
        offsets = stride*(-steps:steps);
        candidateRows = refs(:, 1) + offsets;
        candidateCols = refs(:, 2) + offsets;
        count = sum(candidateRows >= 1 & candidateRows <= lastTopLeft(1), 2) .* ...
            sum(candidateCols >= 1 & candidateCols <= lastTopLeft(2), 2);
        candidateCounts(k, :) = [max(count), mean(count)];
    end

    runs = array2table(measurements, 'VariableNames', ...
        {'Radius', 'Repeat', 'TotalSeconds', 'MatchingSeconds', 'SVDSeconds'});
    [group, radius] = findgroups(runs.Radius);
    summary = table(radius, candidateCounts(:, 1), candidateCounts(:, 2), ...
        splitapply(@median, runs.TotalSeconds, group), ...
        splitapply(@median, runs.MatchingSeconds, group), ...
        splitapply(@median, runs.SVDSeconds, group), ...
        'VariableNames', {'Radius', 'MaxCandidates', 'MeanCandidates', ...
        'TotalSeconds', 'MatchingSeconds', 'SVDSeconds'});
    outputDir = fullfile(fileparts(config.outputDir), 'search-radius-timing');
    if ~isfolder(outputDir)
        mkdir(outputDir);
    end
    writetable(runs, fullfile(outputDir, 'runs.csv'));
    writetable(summary, fullfile(outputDir, 'summary.csv'));
    disp(summary);
end
