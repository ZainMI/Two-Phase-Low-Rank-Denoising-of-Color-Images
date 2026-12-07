function run_texture_comparison()
%RUN_TEXTURE_COMPARISON Compare whole-image and dense-texture PSNR.

    config = experiment_config('photos');
    root = fileparts(fileparts(config.outputDir));
    config.outputDir = fullfile(root, 'results', 'texture-comparison');
    inputs = fullfile(config.outputDir, 'inputs');
    if ~isfolder(inputs)
        mkdir(inputs);
    end
    sources = {fullfile(root, 'data', 'textures', 'kodim01.png'), ...
        fullfile(root, 'data', 'textures', 'kodim13.png'), ...
        fullfile(root, 'figures', 'window-demo', 'photos', 'flower.png'), ...
        fullfile(root, 'figures', 'window-demo', 'clean-tiles.png')};
    names = {'Stone wall', 'Rocky stream', 'Flower', 'Synthetic tiles'};
    ids = {'kodim01', 'kodim13', 'flower', 'tiles'};
    config.imagePaths = cell(size(sources));
    cropStarts = zeros(numel(sources), 2);
    for j = 1:numel(sources)
        raw = imread(sources{j});
        % Use a deterministic native-resolution crop to preserve fine detail.
        top = floor((size(raw, 1) - 144) / 2) + 1;
        left = floor((size(raw, 2) - 192) / 2) + 1;
        assert(top >= 1 && left >= 1 && size(raw, 3) == 3);
        clean = raw(top:top+143, left:left+191, :);
        cropStarts(j, :) = texture_start(double(clean) / 255, 40);
        config.imagePaths{j} = fullfile(inputs, [ids{j} '.png']);
        imwrite(clean, config.imagePaths{j});
    end

    config.noiseSDs255 = [25, 50];
    config.timingRepeats = 1;
    config.diagnosticCases = 1:24;
    config.diagnosticGroupLimit = 1;
    results = run_experiment(config);

    pairs = results.paired(:, {'ImageID', 'NoiseSD255', 'Seed'});
    pairs.RegionRow = zeros(height(pairs), 1);
    pairs.RegionColumn = zeros(height(pairs), 1);
    pairs.WholeDirectDB = zeros(height(pairs), 1);
    pairs.WholeGuidedDB = zeros(height(pairs), 1);
    pairs.TextureDirectDB = zeros(height(pairs), 1);
    pairs.TextureGuidedDB = zeros(height(pairs), 1);
    fig = figure('Visible', 'off', 'Position', [70 70 1220 910], 'Color', 'w');
    theme(fig, 'light');
    layout = tiledlayout(fig, 4, 5, 'Padding', 'compact', 'TileSpacing', 'compact');
    for k = 1:height(pairs)
        item = results.diagnostics(k);
        j = find(pairs.ImageID(k) == string(ids) + ".png", 1);
        start = cropStarts(j, :);
        rr = start(1):start(1)+39;
        cc = start(2):start(2)+39;
        pairs.RegionRow(k) = start(1);
        pairs.RegionColumn(k) = start(2);
        row = results.scores(results.scores.Case == item.caseNumber, :);
        pairs.WholeDirectDB(k) = row.PSNRdB(row.Method == "C");
        pairs.WholeGuidedDB(k) = row.PSNRdB(row.Method == "D");
        direct = item.images{4};
        guided = item.images{5};
        noisy = item.images{1};
        cleanCrop = item.clean(rr, cc, :);
        pairs.TextureDirectDB(k) = region_psnr(direct(rr, cc, :), cleanCrop);
        pairs.TextureGuidedDB(k) = region_psnr(guided(rr, cc, :), cleanCrop);
        if pairs.NoiseSD255(k) == 50 && pairs.Seed(k) == 1
            ax = nexttile(layout);
            show_image(ax, item.clean);
            rectangle(ax, 'Position', [start(2)-.5, start(1)-.5, 40, 40], ...
                'EdgeColor', [1 .86 .2], 'LineWidth', 1.6);
            title(ax, names{j});
            panels = {cleanCrop, noisy(rr, cc, :), direct(rr, cc, :), guided(rr, cc, :)};
            labels = {'Clean crop', 'Noisy crop', ...
                sprintf('Direct | %.2f dB', pairs.TextureDirectDB(k)), ...
                sprintf('Guided | %.2f dB', pairs.TextureGuidedDB(k))};
            for panel = 1:4
                ax = nexttile(layout);
                show_image(ax, panels{panel});
                title(ax, labels{panel});
            end
        end
    end
    pairs.WholeGainDB = pairs.WholeGuidedDB - pairs.WholeDirectDB;
    pairs.TextureGainDB = pairs.TextureGuidedDB - pairs.TextureDirectDB;
    [group, idsOut, noise] = findgroups(pairs.ImageID, pairs.NoiseSD255);
    summary = table(idsOut, noise, ...
        splitapply(@numel, pairs.TextureGainDB, group), ...
        splitapply(@mean, pairs.WholeGainDB, group), ...
        splitapply(@mean, pairs.TextureGainDB, group), ...
        splitapply(@min, pairs.TextureGainDB, group), ...
        splitapply(@max, pairs.TextureGainDB, group), ...
        splitapply(@(gain) sum(gain > 1e-9), pairs.TextureGainDB, group), ...
        'VariableNames', {'ImageID', 'NoiseSD255', 'Pairs', 'WholeMeanGainDB', ...
        'TextureMeanGainDB', 'TextureMinGainDB', 'TextureMaxGainDB', 'TextureWins'});
    assert(height(pairs) == 24 && all(summary.Pairs == 3));
    writetable(pairs, fullfile(config.outputDir, 'texture-pairs.csv'));
    writetable(summary, fullfile(config.outputDir, 'texture-summary.csv'));
    title(layout, 'Dense texture close-ups at noise SD 50, seed 1');
    basePath = fullfile(config.outputDir, 'texture-comparison');
    savefig(fig, [basePath '.fig']);
    exportgraphics(fig, [basePath '.png'], 'Resolution', 180);
    exportgraphics(fig, [basePath '.pdf']);
    exportgraphics(fig, [basePath '.svg'], 'ContentType', 'vector');
    close(fig);
    disp(summary);
end

function start = texture_start(rgb, width)
    gray = mean(rgb, 3);
    low = conv2(gray, ones(5) / 25, 'valid');
    residual = (gray(3:end-2, 3:end-2) - low).^2;
    sorted = sort(residual(:));
    cap = sorted(ceil(0.95 * numel(sorted)));
    energy = conv2(min(residual, cap), ones(width), 'valid');
    [~, index] = max(energy(:));
    [row, col] = ind2sub(size(energy), index);
    start = [row, col] + 2;
end

function score = region_psnr(output, clean)
    difference = min(max(output, 0), 1) - clean;
    score = -10 * log10(mean(difference(:).^2));
end

function show_image(ax, values)
    panel = image(ax, min(max(values, 0), 1));
    panel.Interpolation = 'nearest';
    axis(ax, 'image', 'off');
end
