function run_photo_sweep(outputDir, settingIndices)
%RUN_PHOTO_SWEEP Run paired MATLAB comparisons on three prepared photographs.
% Run from the repository root after addpath('matlab').

    base = experiment_config('photos');
    if nargin == 0 || isempty(outputDir)
        outputDir = fullfile(fileparts(base.outputDir), 'photo-sweep');
    end
    % Columns are Gaussian standard deviation and full filter width, in pixels.
    guides = [0.6, 5; 1, 3; 1, 5; 1, 9; 1.6, 5];
    radii = [6, 10, 14];
    [guideGrid, radiusGrid] = ndgrid(1:size(guides, 1), radii);
    if nargin < 2
        settingIndices = 1:numel(guideGrid);
    end
    base.timingRepeats = 1;
    base.diagnosticCases = 1:27;
    base.diagnosticGroupLimit = 32;
    base.diagnosticImageCases = [];
    for index = settingIndices(:).'
        radius = radiusGrid(index);
        guideIndex = guideGrid(index);
        config = base;
        config.settings.searchRadius = radius;
        config.settings.guideSigma = guides(guideIndex, 1);
        config.settings.guideRadius = (guides(guideIndex, 2) - 1) / 2;
        if radius == 10 && guideIndex == 3
            % One display example per image, at SD 25 and seed 1.
            config.diagnosticImageCases = [4, 13, 22];
        end
        name = sprintf('radius%02d-guide%d', radius, guideIndex);
        config.outputDir = fullfile(outputDir, name);
        if isfile(fullfile(config.outputDir, 'experiment.mat'))
            fprintf('Using completed setting %s\n', name);
            continue;
        end
        fprintf('\n%s | Sigma %g | width %d\n', name, guides(guideIndex, :));
        run_experiment(config);
    end
end
