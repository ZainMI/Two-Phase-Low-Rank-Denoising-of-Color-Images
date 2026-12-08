function plot_temple_tower_closeup()
%PLOT_TEMPLE_TOWER_CLOSEUP Compare a rectangular tower crop from saved outputs.

    root = fileparts(fileparts(mfilename('fullpath')));
    outputDir = fullfile(root, 'results', 'photo-sweep');
    saved = load(fullfile(outputDir, 'radius10-guide3', 'experiment.mat'), 'results');
    results = saved.results;
    scores = results.scores(results.scores.ImageID == "temple.png" & ...
        results.scores.NoiseSD255 == 25 & results.scores.Seed == 1, :);
    item = results.diagnostics([results.diagnostics.caseNumber] == scores.Case(1));
    rows = 11:130;
    columns = 9:115;
    mask = false(size(item.clean, 1), size(item.clean, 2));
    mask(rows, columns) = true;
    cleanCrop = item.clean(rows, columns, :);
    methodRows = [1 4 5 6];
    regionPSNR = zeros(numel(methodRows), 1);
    crops = cell(1, numel(methodRows));
    for k = 1:numel(methodRows)
        output = item.images{methodRows(k)};
        crops{k} = min(max(output(rows, columns, :), 0), 1);
        difference = crops{k} - cleanCrop;
        regionPSNR(k) = -10 * log10(mean(difference(:).^2));
    end
    comparison = table(scores.Method(methodRows), scores.PSNRdB(methodRows), regionPSNR, ...
        'VariableNames', {'Method', 'WholeImagePSNRdB', 'BoxPSNRdB'});
    writetable(comparison, fullfile(outputDir, 'temple-tower-box-psnr.csv'));
    imwrite(mask, fullfile(outputDir, 'temple-tower-box-mask.png'));
    disp(comparison);

    fig = figure('Visible', 'off', 'Position', [50 50 1400 305], 'Color', 'w');
    theme(fig, 'light');
    layout = tiledlayout(fig, 1, 5, 'Padding', 'compact', 'TileSpacing', 'compact');
    panels = {item.clean, cleanCrop, crops{1}, crops{2}, crops{3}};
    labels = {'Temple', 'Clean crop', 'Noisy crop', ...
        sprintf('Direct | %.2f dB', regionPSNR(2)), ...
        sprintf('Guided | %.2f dB', regionPSNR(3))};
    for k = 1:numel(panels)
        ax = nexttile(layout);
        panel = image(ax, panels{k});
        panel.Interpolation = 'nearest';
        axis(ax, 'image', 'off');
        title(ax, labels{k}, 'FontSize', 16);
        if k == 1
            position = [columns(1)-.5, rows(1)-.5, numel(columns), numel(rows)];
            rectangle(ax, 'Position', position, 'EdgeColor', 'k', 'LineWidth', 3.5);
            rectangle(ax, 'Position', position, 'EdgeColor', [1 .86 .2], 'LineWidth', 1.75);
        end
    end
    basePath = fullfile(outputDir, 'temple-tower-closeup');
    savefig(fig, [basePath '.fig']);
    exportgraphics(fig, [basePath '.png'], 'Resolution', 180);
    close(fig);
end
