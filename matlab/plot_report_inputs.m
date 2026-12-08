function plot_report_inputs()
%PLOT_REPORT_INPUTS Show the clean inputs and scored regions in the report.

    root = fileparts(fileparts(mfilename('fullpath')));
    photos = fullfile(root, 'figures', 'window-demo', 'photos');
    sweepDir = fullfile(root, 'results', 'photo-sweep');
    textureDir = fullfile(root, 'results', 'texture-comparison');
    ids = ["flower.png", "temple.png", "kodim01.png", "kodim13.png", "tiles.png"];
    names = ["Flower", "Temple", "Stone wall", "Rocky stream", "Synthetic tiles"];
    textureInputs = fullfile(textureDir, 'inputs');
    regions = readtable(fullfile(textureDir, 'texture-pairs.csv'), 'TextType', 'string');
    flower = imread(fullfile(photos, 'flower.png'));
    assert(isequal(flower, imread(fullfile(textureInputs, 'flower.png'))), ...
        'The sweep and texture comparison used different flower inputs.');
    temple = imread(fullfile(photos, 'temple.png'));
    towerMask = imread(fullfile(sweepDir, 'temple-tower-box-mask.png'));
    [rows, columns] = find(towerMask);
    towerBox = [min(columns)-.5, min(rows)-.5, ...
        max(columns)-min(columns)+1, max(rows)-min(rows)+1];

    fig = figure('Visible', 'off', 'Color', 'w', 'Position', [50 50 1190 220]);
    theme(fig, 'light');
    layout = tiledlayout(fig, 1, numel(ids), 'Padding', 'compact', 'TileSpacing', 'compact');
    for j = 1:numel(ids)
        if ids(j) == "temple.png"
            clean = temple;
            box = towerBox;
        else
            clean = imread(fullfile(textureInputs, ids(j)));
            region = unique(regions(regions.ImageID == ids(j), {'RegionRow', 'RegionColumn'}));
            assert(height(region) == 1, 'Expected one fixed texture square per image.');
            box = [region.RegionColumn-.5, region.RegionRow-.5, 40, 40];
        end
        ax = nexttile(layout);
        panel = image(ax, clean);
        panel.Interpolation = 'nearest';
        axis(ax, 'image', 'off');
        title(ax, names(j), 'FontSize', 17, 'Interpreter', 'none');
        rectangle(ax, 'Position', box, 'EdgeColor', 'k', 'LineWidth', 3.2);
        rectangle(ax, 'Position', box, 'EdgeColor', [1 .86 .2], 'LineWidth', 1.6);
    end
    basePath = fullfile(textureDir, 'report-clean-inputs');
    savefig(fig, [basePath '.fig']);
    exportgraphics(fig, [basePath '.png'], 'Resolution', 180);
    exportgraphics(fig, [basePath '.pdf'], 'ContentType', 'vector');
    close(fig);
end
