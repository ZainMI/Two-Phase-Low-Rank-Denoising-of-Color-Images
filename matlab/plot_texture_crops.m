function plot_texture_crops(results, pairs, noiseSD, outputDir, imageIDs)
%PLOT_TEXTURE_CROPS Show representative aligned crops from saved results.

    names = {'Stone wall', 'Rocky stream', 'Flower', 'Synthetic tiles'};
    ids = ["kodim01.png", "kodim13.png", "flower.png", "tiles.png"];
    baseName = sprintf('texture-closeups-sd%d', noiseSD);
    if nargin >= 5
        imageIDs = string(imageIDs);
        [known, order] = ismember(imageIDs, ids);
        assert(~isempty(imageIDs) && all(known(:)), 'Unknown texture image requested.');
        ids = ids(order);
        names = names(order);
        baseName = sprintf('%s-%s', baseName, strjoin(erase(ids, '.png'), '-'));
    end
    headers = {'', 'Clean', 'Noisy', 'Direct', 'Guided'};
    nImages = numel(ids);
    fig = figure('Visible', 'off', 'Position', [70 70 1220 220*nImages+30], 'Color', 'w');
    theme(fig, 'light');
    layout = tiledlayout(fig, nImages, 5, 'Padding', 'compact', 'TileSpacing', 'compact');
    for j = 1:nImages
        row = pairs(pairs.ImageID == ids(j) & pairs.NoiseSD255 == noiseSD & pairs.Seed == 1, :);
        source = results.paired.ImageID == ids(j) & results.paired.NoiseSD255 == noiseSD & ...
            results.paired.Seed == 1;
        item = results.diagnostics([results.diagnostics.caseNumber] == results.paired.Case(source));
        assert(isscalar(item) && height(row) == 1);
        rr = row.RegionRow:row.RegionRow+39;
        cc = row.RegionColumn:row.RegionColumn+39;
        panels = {item.clean, item.clean(rr, cc, :), item.images{1}(rr, cc, :), ...
            item.images{4}(rr, cc, :), item.images{5}(rr, cc, :)};
        for panel = 1:numel(panels)
            ax = nexttile(layout);
            values = image(ax, min(max(panels{panel}, 0), 1));
            values.Interpolation = 'nearest';
            axis(ax, 'image', 'off');
            if panel == 1
                rectangle(ax, 'Position', [cc(1)-.5, rr(1)-.5, 40, 40], ...
                    'EdgeColor', [1 .86 .2], 'LineWidth', 1.6);
                title(ax, names{j}, 'FontSize', 12);
            elseif j == 1
                title(ax, headers{panel}, 'FontSize', 12);
            end
            if panel == 4 || panel == 5
                scores = [row.TextureDirectDB, row.TextureGuidedDB];
                text(ax, .5, -.04, sprintf('%.2f dB', scores(panel-3)), ...
                    'Units', 'normalized', 'HorizontalAlignment', 'center', ...
                    'VerticalAlignment', 'top', 'FontSize', 11, 'Clipping', 'off');
            end
        end
    end
    basePath = fullfile(outputDir, baseName);
    savefig(fig, [basePath '.fig']);
    exportgraphics(fig, [basePath '.png'], 'Resolution', 180);
    exportgraphics(fig, [basePath '.pdf']);
    close(fig);
end
