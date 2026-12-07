function results = run_experiment(config)
%RUN_EXPERIMENT Single entry point for the paired RGB denoising experiment.
% Run with no arguments for development. Use experiment_config('test') for
% held-out images or experiment_config('photos') for the sample photographs.

    if nargin == 0
        config = experiment_config();
    end
    validateattributes(config.noiseSDs255, {'numeric'}, ...
        {'vector', 'nonempty', 'real', 'finite', 'nonnegative'});
    validateattributes(config.seeds, {'numeric'}, ...
        {'vector', 'nonempty', 'integer', 'nonnegative', '<=', 2^32-1});
    validateattributes(config.timingRepeats, {'numeric'}, {'scalar', 'integer', 'positive'});
    validateattributes(config.diagnosticGroupLimit, {'numeric'}, {'scalar', 'integer', 'positive'});

    paths = image_paths(config);
    isDemo = isempty(paths);
    if isDemo
        if ~config.allowDemo
            error('run_experiment:NoImages', 'Add clean images to %s.', config.imageDir);
        end
        paths = {'synthetic-demo'};
        fprintf('No development images found. Running a synthetic smoke case.\n');
    end

    rngBefore = rng;
    cleanup = onCleanup(@() rng(rngBefore)); %#ok<NASGU>
    methodIDs = {'Noisy', 'A', 'B', 'C', 'D', 'E'};
    caseCount = numel(paths) * numel(config.noiseSDs255) * numel(config.seeds);
    scoreRows = cell(caseCount * numel(methodIDs), 1);
    pairedRows = cell(caseCount, 1);
    diagnosticRows = {};
    caseNumber = 0;

    for imageIndex = 1:numel(paths)
        if isDemo
            clean = demo_image();
            imageID = paths{imageIndex};
        else
            [clean, imageID] = read_image(paths{imageIndex});
        end
        for sd255 = config.noiseSDs255(:).'
            for seed = config.seeds(:).'
                caseNumber = caseNumber + 1;
                settings = config.settings;
                settings.noiseSD = sd255 / 255;
                rng(seed, 'twister');
                noisy = clean + settings.noiseSD * randn(size(clean));
                if caseNumber == 1 && config.warmup
                    evaluate_methods(noisy, settings);
                end

                timingSamples = zeros(numel(methodIDs), 8, config.timingRepeats);
                for repeat = 1:config.timingRepeats
                    [images, sample, groupInfo] = evaluate_methods(noisy, settings);
                    timingSamples(:, :, repeat) = sample;
                end
                seconds = median(timingSamples, 3);
                scores = zeros(numel(methodIDs), 1);
                for method = 1:numel(methodIDs)
                    output = min(max(images{method}, 0), 1);
                    mse = mean((output(:) - clean(:)).^2);
                    scores(method) = -10 * log10(mse);
                    scoreIndex = (caseNumber - 1) * numel(methodIDs) + method;
                    scoreRows{scoreIndex} = struct( ...
                        'Case', caseNumber, 'ImageID', string(imageID), ...
                        'NoiseSD255', sd255, 'Seed', seed, ...
                        'Method', string(methodIDs{method}), 'PSNRdB', scores(method), ...
                        'TotalSeconds', seconds(method, 1), 'GuideSeconds', seconds(method, 2), ...
                        'MatchingSeconds', seconds(method, 3), 'AssemblySeconds', seconds(method, 4), ...
                        'SVDSeconds', seconds(method, 5), 'GroupRebuildSeconds', seconds(method, 6), ...
                        'AggregationSeconds', seconds(method, 7), 'MeanRetainedRank', seconds(method, 8));
                end

                guideOperations = 0;
                if settings.guideSigma > 0 && settings.guideRadius > 0
                    filterWidth = 2 * settings.guideRadius + 1;
                    guideOperations = 2 * (2 * filterWidth - 1) * numel(clean);
                end
                pairedRows{caseNumber} = struct( ...
                    'Case', caseNumber, 'ImageID', string(imageID), ...
                    'NoiseSD255', sd255, 'Seed', seed, ...
                    'PSNRGainDB', scores(5) - scores(4), ...
                    'GuideArithmeticOperations', guideOperations, ...
                    'MeanRetainedRankChange', seconds(5, 8) - seconds(4, 8), ...
                    'ExtraSeconds', median(reshape( ...
                        timingSamples(5, 1, :) - timingSamples(4, 1, :), [], 1)));

                if ismember(caseNumber, config.diagnosticCases)
                    keepImages = ~isfield(config, 'diagnosticImageCases') || ...
                        ismember(caseNumber, config.diagnosticImageCases);
                    diagnosticRows{end+1} = summarize_case( ... %#ok<AGROW>
                        caseNumber, clean, images, groupInfo, settings, config.diagnosticGroupLimit, keepImages);
                end
                fprintf('%s | SD %g | seed %d | D - C: %+.3f dB, %+.3f s\n', ...
                    imageID, sd255, seed, pairedRows{caseNumber}.PSNRGainDB, ...
                    pairedRows{caseNumber}.ExtraSeconds);
            end
        end
    end

    results.scores = struct2table(vertcat(scoreRows{:}));
    results.paired = struct2table(vertcat(pairedRows{:}));
    results.diagnostics = [diagnosticRows{:}];
    results.config = config;
    results.imagePaths = paths;
    results.isDemo = isDemo;
    results.randomGenerator = 'twister';
    results.matlabRelease = version('-release');
    results.computer = computer;

    outputDir = config.outputDir;
    if isDemo
        outputDir = fullfile(outputDir, 'synthetic-demo');
    end
    if ~exist(outputDir, 'dir')
        mkdir(outputDir);
    end
    writetable(results.scores, fullfile(outputDir, 'scores.csv'));
    writetable(results.paired, fullfile(outputDir, 'paired.csv'));
    save(fullfile(outputDir, 'experiment.mat'), 'results', '-v7');
    fprintf('Saved experiment outputs to %s\n', outputDir);
end

function [images, seconds, groupInfo] = evaluate_methods(noisy, settings)
    % Columns are total, guide, matching, assembly, SVD, rebuild, aggregation, rank.
    seconds = NaN(6, 8);
    images = cell(6, 1);
    images{1} = noisy;

    start = tic;
    images{2} = global_svd(noisy, settings);
    seconds(2, 1) = toc(start);
    start = tic;
    images{3} = block_svd(noisy, settings);
    seconds(3, 1) = toc(start);

    [images{4}, direct, directTime, directRefs, directRanks] = ...
        grouped_svd(noisy, noisy, settings);
    seconds(4, :) = timing_row(directTime, 0, directRanks);

    start = tic;
    guide = make_guide(noisy, settings);
    guideSeconds = toc(start);
    [images{5}, guided, guidedTime, guidedRefs, guidedRanks] = ...
        grouped_svd(noisy, guide, settings);
    seconds(5, :) = timing_row(guidedTime, guideSeconds, guidedRanks);
    images{6} = guide;
    seconds(6, 1:2) = guideSeconds;

    if ~isequal(directRefs, guidedRefs)
        error('run_experiment:ReferenceGrid', 'The reference grids differ between C and D.');
    end
    groupInfo.referenceCoordinates = directRefs;
    groupInfo.direct = direct;
    groupInfo.guided = guided;
end

function row = timing_row(times, guide, ranks)
    row = [times.total + guide, guide, times.matching, times.assembly, ...
        times.svd, times.rebuild, times.aggregation, mean(ranks)];
end

function item = summarize_case(caseNumber, clean, images, groups, settings, limit, keepImages)
    count = numel(groups.direct);
    sampled = unique(round(linspace(1, count, min(count, limit))));
    item.caseNumber = caseNumber;
    item.referenceCoordinates = groups.referenceCoordinates(sampled, :);
    item.directGroups = groups.direct(sampled);
    item.guidedGroups = groups.guided(sampled);
    item.direct = clean_group_diagnostics(clean, item.directGroups, settings);
    item.guided = clean_group_diagnostics(clean, item.guidedGroups, settings);
    item.clean = [];
    item.images = {};
    if keepImages
        item.clean = clean;
        item.images = images; % Same order as score rows, before output clipping.
    end
end

function paths = image_paths(config)
    if ~isempty(config.imagePaths)
        suppliedPaths = string(config.imagePaths);
        paths = cellstr(suppliedPaths(:));
        return;
    end
    entries = dir(fullfile(config.imageDir, '*'));
    paths = {};
    extensions = {'.png', '.jpg', '.jpeg', '.tif', '.tiff', '.bmp'};
    for index = 1:numel(entries)
        [~, ~, extension] = fileparts(entries(index).name);
        if ~entries(index).isdir && any(strcmpi(extension, extensions))
            paths{end+1, 1} = fullfile(config.imageDir, entries(index).name); %#ok<AGROW>
        end
    end
    paths = sort(paths);
end

function [image, id] = read_image(path)
    [~, name, extension] = fileparts(path);
    id = [name, extension];
    [raw, map] = imread(path);
    if ~isempty(map)
        image = ind2rgb(raw, map);
    elseif isinteger(raw)
        image = double(raw) / double(intmax(class(raw)));
    else
        image = double(raw);
    end
    if ismatrix(image)
        image = repmat(image, 1, 1, 3);
    end
    if ndims(image) ~= 3 || size(image, 3) ~= 3 || ...
            any(~isfinite(image(:)) | image(:) < 0 | image(:) > 1)
        error('run_experiment:ImageFormat', 'Expected RGB image values in [0,1]: %s.', path);
    end
end

function image = demo_image()
    [x, y] = meshgrid(0:79, 0:63);
    stripe = double(mod(x, 16) < 8);
    band = double(mod(y, 16) < 10);
    image = cat(3, 0.1 + 0.65 * stripe, 0.2 + 0.5 * band, ...
        0.15 + 0.55 * stripe .* band);
end
