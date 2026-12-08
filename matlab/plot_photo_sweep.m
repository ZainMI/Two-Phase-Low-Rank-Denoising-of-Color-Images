function plot_photo_sweep(inputDir, imageIDs)
%PLOT_PHOTO_SWEEP Summarize matched cases and export figures from MATLAB.

    if nargin == 0 || isempty(inputDir)
        config = experiment_config('photos');
        inputDir = fullfile(fileparts(config.outputDir), 'photo-sweep');
    end
    runs = dir(fullfile(inputDir, 'radius*-guide*', 'experiment.mat'));
    assert(numel(runs) == 15, 'Expected 15 completed settings.');
    reportDir = inputDir;
    if nargin < 2
        imageIDs = strings(0, 1);
    else
        imageIDs = unique(string(imageIDs));
        reportDir = fullfile(inputDir, char(strjoin(erase(imageIDs, '.png'), '-')));
    end
    outputDir = fullfile(reportDir, 'figures');
    if ~isfolder(outputDir)
        mkdir(outputDir);
    end
    cases = table();
    scores = table();
    anchor = [];
    for index = 1:numel(runs)
        sample = load(fullfile(runs(index).folder, runs(index).name), 'results');
        run = sample.results;
        settings = run.config.settings;
        radius = settings.searchRadius;
        sigma = settings.guideSigma;
        width = 2 * settings.guideRadius + 1;
        t = run.paired;
        assert(height(t) == 27 && numel(run.diagnostics) == 27);
        assert(height(run.scores) == 6 * height(t));
        assert(all(isfinite(run.scores.PSNRdB)));
        t.SearchRadius = repmat(radius, height(t), 1);
        t.BlurSigma = repmat(sigma, height(t), 1);
        t.BlurWidth = repmat(width, height(t), 1);
        f = run.scores;
        f.SearchRadius = repmat(radius, height(f), 1);
        f.BlurSigma = repmat(sigma, height(f), 1);
        f.BlurWidth = repmat(width, height(f), 1);
        for j = 1:height(t)
            diagnostic = run.diagnostics(j);
            assert(diagnostic.caseNumber == t.Case(j));
            for rankIndex = 1:numel(settings.diagnosticRanks)
                rank = settings.diagnosticRanks(rankIndex);
                field = sprintf('Rank%dErrorChange', rank);
                t.(field)(j, 1) = mean(diagnostic.guided.relativeErrors(:, rankIndex) - ...
                    diagnostic.direct.relativeErrors(:, rankIndex));
            end
        end
        if radius == 10 && sigma == 1 && width == 5
            anchor = run;
        end
        cases = [cases; t]; %#ok<AGROW>
        scores = [scores; f]; %#ok<AGROW>
    end
    if ~isempty(imageIDs)
        assert(all(ismember(imageIDs, cases.ImageID)), 'Unknown image in saved sweep.');
        cases = cases(ismember(cases.ImageID, imageIDs), :);
        scores = scores(ismember(scores.ImageID, imageIDs), :);
    end
    imageCount = numel(unique(cases.ImageID));
    seedCount = numel(unique(cases.Seed));
    writetable(cases, fullfile(reportDir, 'all-paired.csv'));
    writetable(scores, fullfile(reportDir, 'all-scores.csv'));
    [group, noise, radius, sigma, width] = findgroups(cases.NoiseSD255, ...
        cases.SearchRadius, cases.BlurSigma, cases.BlurWidth);
    gain = cases.PSNRGainDB;
    summary = table(noise, radius, sigma, width, splitapply(@numel, gain, group), ...
        splitapply(@mean, gain, group), splitapply(@median, gain, group), ...
        splitapply(@min, gain, group), splitapply(@max, gain, group), ...
        splitapply(@(x) sum(x > 1e-9), gain, group), ...
        splitapply(@(x) sum(x < -1e-9), gain, group), ...
        splitapply(@mean, cases.Rank4ErrorChange, group), 'VariableNames', ...
        {'NoiseSD255', 'SearchRadius', 'BlurSigma', 'BlurWidth', 'Pairs', ...
        'MeanGainDB', 'MedianGainDB', 'MinGainDB', 'MaxGainDB', 'Wins', 'Losses', ...
        'MeanRank4ErrorChange'});
    assert(all(summary.Pairs == imageCount * seedCount) && ~isempty(anchor));
    writetable(summary, fullfile(reportDir, 'summary.csv'));
    disp(summary(summary.SearchRadius == 10 & summary.BlurSigma == 1 & summary.BlurWidth == 5, :));

    radii = unique(radius);
    noises = unique(noise);
    guides = [0.6, 5; 1, 3; 1, 5; 1, 9; 1.6, 5];
    guideLabels = compose('%.1f / %d', guides(:,1), guides(:,2));
    fig = figure('Visible', 'off', 'Position', [50 50 1120 480], 'Color', 'w');
    theme(fig, 'light');
    layout = tiledlayout(fig, 1, 3, 'Padding', 'compact');
    bound = max(abs(summary.MeanGainDB));
    for j = 1:numel(noises)
        values = NaN(numel(radii), size(guides, 1));
        for r = 1:numel(radii)
            for g = 1:size(guides, 1)
                mask = noise == noises(j) & radius == radii(r) & ...
                    sigma == guides(g, 1) & width == guides(g, 2);
                values(r, g) = summary.MeanGainDB(mask);
            end
        end
        ax = nexttile(layout);
        imagesc(ax, values, [-max(bound, eps), max(bound, eps)]);
        ax.XTick = 1:numel(guideLabels);
        ax.XTickLabel = guideLabels;
        ax.XTickLabelRotation = 28;
        ax.YTick = 1:numel(radii);
        ax.YTickLabel = compose('%d', radii);
        xlabel(ax, 'Blur SD / filter width (px)');
        ylabel(ax, 'Search radius (px)');
        title(ax, sprintf('Noise SD %d (0–255 scale)', noises(j)));
        for r = 1:numel(radii)
            for g = 1:size(guides, 1)
                value = values(r,g);
                ink = [0 0 0];
                if abs(value) > 0.57 * bound
                    ink = [1 1 1];
                end
                text(ax, g, r, sprintf('%+.3f', value), 'Color', ink, ...
                    'HorizontalAlignment', 'center', 'FontSize', 9);
            end
        end
    end
    colors = interp1([0, .5, 1], [.12 .34 .63; .96 .96 .96; .62 .19 .11], linspace(0,1,257));
    colormap(fig, colors);
    cb = colorbar(ax);
    cb.Label.String = 'Guided minus direct PSNR (dB)';
    title(layout, sprintf('Mean paired change across %d photos and %d noise draws', imageCount, seedCount));
    save_figure(fig, outputDir, 'psnr-sweep');

    anchorMask = cases.SearchRadius == 10 & cases.BlurSigma == 1 & cases.BlurWidth == 5;
    anchorCases = cases(anchorMask, :);
    fig = figure('Visible', 'off', 'Position', [50 50 930 370], 'Color', 'w');
    theme(fig, 'light');
    layout = tiledlayout(fig, 1, 2, 'Padding', 'compact');
    fields = {'PSNRGainDB', 'Rank4ErrorChange'};
    labels = {'PSNR change (dB)', 'Relative rank-4 error change'};
    names = unique(anchorCases.ImageID);
    for panel = 1:2
        ax = nexttile(layout);
        hold(ax, 'on');
        for j = 1:numel(names)
            samples = anchorCases(anchorCases.ImageID == names(j), :);
            offsets = (j - (numel(names) + 1)/2) * 1.5 + (double(samples.Seed) - 2) * .30;
            scatter(ax, samples.NoiseSD255 + offsets, samples.(fields{panel}), ...
                30, 'filled', 'DisplayName', erase(names(j), '.png'));
        end
        yline(ax, 0, ':', 'HandleVisibility', 'off');
        xlabel(ax, 'Noise SD (0–255 scale)');
        ylabel(ax, labels{panel});
        xticks(ax, noises);
        legend(ax, 'Location', 'best');
        grid(ax, 'on');
    end
    title(layout, 'Search radius 10 px, blur SD 1 px, filter width 5 px');
    save_figure(fig, outputDir, 'anchor-pairs');

    anchor.scores = anchor.scores(ismember(anchor.scores.ImageID, unique(cases.ImageID)), :);
    shown = ismember([anchor.diagnostics.caseNumber], anchor.scores.Case);
    anchor.diagnostics = anchor.diagnostics(shown);
    fig = figure('Visible', 'off', 'Position', [50 50 1220 250*imageCount], 'Color', 'w');
    theme(fig, 'light');
    layout = tiledlayout(fig, imageCount, 5, 'Padding', 'compact', 'TileSpacing', 'compact');
    for index = 1:numel(anchor.diagnostics)
        item = anchor.diagnostics(index);
        if isempty(item.images)
            continue;
        end
        row = anchor.scores(anchor.scores.Case == item.caseNumber, :);
        images = {item.clean, item.images{1}, item.images{4}, item.images{5}, item.images{6}};
        captions = {'Clean', 'Noisy', 'Direct SVD', 'Guided SVD', 'Blur only'};
        methods = [0, 1, 4, 5, 6];
        for j = 1:5
            ax = nexttile(layout);
            image(ax, min(max(images{j}, 0), 1));
            axis(ax, 'image', 'off');
            caption = captions{j};
            if j == 1
                caption = sprintf('%s | Clean', char(erase(row.ImageID(1), '.png')));
            else
                caption = sprintf('%s | %.2f dB', caption, row.PSNRdB(methods(j)));
            end
            title(ax, caption);
        end
    end
    title(layout, 'Photograph reconstructions at noise SD 25');
    save_figure(fig, outputDir, 'reconstructions');

    fig = figure('Visible', 'off', 'Position', [50 50 880 230*imageCount], 'Color', 'w');
    theme(fig, 'light');
    layout = tiledlayout(fig, imageCount, 4, 'Padding', 'compact', 'TileSpacing', 'compact');
    for index = 1:numel(anchor.diagnostics)
        item = anchor.diagnostics(index);
        if isempty(item.images)
            continue;
        end
        row = anchor.scores(anchor.scores.Case == item.caseNumber, :);
        [rows, cols] = detail_crop(item.clean, 40);
        images = {item.clean, item.images{1}, item.images{4}, item.images{5}};
        captions = {'Clean', 'Noisy', 'Direct SVD', 'Guided SVD'};
        for j = 1:4
            ax = nexttile(layout);
            crop = min(max(images{j}(rows, cols, :), 0), 1);
            picture = image(ax, crop);
            picture.Interpolation = 'nearest';
            axis(ax, 'image', 'off');
            caption = captions{j};
            if j == 1
                caption = sprintf('%s | Clean', char(erase(row.ImageID(1), '.png')));
            end
            title(ax, caption);
        end
    end
    title(layout, 'Aligned crops selected by strongest clean-image edge energy');
    save_figure(fig, outputDir, 'detail-crops');
end

function [rows, cols] = detail_crop(clean, width)
    gray = mean(clean, 3);
    horizontal = [diff(gray, 1, 2), zeros(size(gray, 1), 1)];
    vertical = [diff(gray, 1, 1); zeros(1, size(gray, 2))];
    edgeEnergy = conv2(horizontal.^2 + vertical.^2, ones(width), 'valid');
    [~, index] = max(edgeEnergy(:));
    [row, col] = ind2sub(size(edgeEnergy), index);
    rows = row:row + width - 1;
    cols = col:col + width - 1;
end

function save_figure(fig, outputDir, name)
    savefig(fig, fullfile(outputDir, [name '.fig']));
    exportgraphics(fig, fullfile(outputDir, [name '.png']), 'Resolution', 180);
    exportgraphics(fig, fullfile(outputDir, [name '.pdf']));
    exportgraphics(fig, fullfile(outputDir, [name '.svg']), 'ContentType', 'vector');
    close(fig);
end
