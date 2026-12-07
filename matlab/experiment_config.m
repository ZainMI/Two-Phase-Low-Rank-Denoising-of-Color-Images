function config = experiment_config(split)
%EXPERIMENT_CONFIG Defaults for run_experiment. Noise levels use 0--255 units.

    if nargin == 0
        split = 'dev';
    end
    split = validatestring(split, {'dev', 'test', 'photos'});
    root = fileparts(fileparts(mfilename('fullpath')));
    config.split = split;
    config.imageDir = fullfile(root, 'data', split);
    config.imagePaths = {};
    config.outputDir = fullfile(root, 'results', split);
    config.allowDemo = strcmp(split, 'dev');
    config.noiseSDs255 = 25;
    config.seeds = 1;
    config.warmup = true;
    config.timingRepeats = 1;
    config.diagnosticCases = 1;
    config.diagnosticGroupLimit = 128;

    if strcmp(split, 'photos')
        config.imageDir = fullfile(root, 'figures', 'window-demo', 'photos');
    end

    if ~strcmp(split, 'dev')
        config.noiseSDs255 = [10, 25, 50];
        config.seeds = [1, 2, 3];
        config.timingRepeats = 3;
    end

    settings.patchSize = 8;
    settings.blockSize = 8;
    settings.referenceStride = 4;
    settings.candidateStride = 2;
    settings.searchRadius = 10;
    settings.groupSize = 32;
    settings.guideSigma = 1;
    settings.guideRadius = 2;
    settings.thresholdScale = 0.6;
    settings.diagnosticRanks = [1, 2, 4, 8];
    config.settings = settings;
end
