function RUN_PROJECT
% RUN_PROJECT Open the interactive menu for the image-denoising project.
% The menu does not run an experiment until a user selects a stage.

%% 1. INITIALIZATION
projectRoot = fileparts(mfilename('fullpath'));
sourceFolder = fullfile(projectRoot, 'src');
helperFolder = fullfile(sourceFolder, 'helpers');

if ~isfolder(sourceFolder)
    error('RUN_PROJECT:MissingSourceFolder', ...
        'The src folder was not found beside RUN_PROJECT.m.');
end

addpath(sourceFolder);
if isfolder(helperFolder)
    addpath(genpath(helperFolder));
end

clc;
fprintf('============================================\n');
fprintf('      DIGITAL IMAGE PROCESSING PROJECT\n');
fprintf('      ADAPTIVE IMAGE DENOISING\n');
fprintf('============================================\n');
fprintf('Project folder: %s\n', projectRoot);

%% 2. DISPLAY MENU AND RUN THE SELECTED STAGE
while true
    fprintf('\nChoose a project stage:\n');
    fprintf('  1. Prepare Datasets\n');
    fprintf('  2. Generate Noise\n');
    fprintf('  3. Run Baseline Evaluation\n');
    fprintf('  4. Run Complete Baseline Pipeline\n');
    fprintf('  5. Exit\n\n');

    choice = strtrim(input('Please select an option: ', 's'));
    switch choice
        case '1'
            run_project_stage(projectRoot, 'prepare_datasets.m', ...
                'STEP 1 - DATASET PREPARATION');
        case '2'
            run_project_stage(projectRoot, 'generate_noise.m', ...
                'STEP 2 - NOISE GENERATION');
        case '3'
            run_project_stage(projectRoot, 'run_baselines.m', ...
                'STEP 3 - BASELINE EVALUATION');
        case '4'
            run_complete_pipeline(projectRoot);
        case '5'
            fprintf('\nProject menu closed. Goodbye.\n');
            return;
        otherwise
            fprintf(2, '\nPlease enter a number from 1 to 5.\n');
    end
end
end

function run_complete_pipeline(projectRoot)
%% Run all baseline stages in their required order.
stages = { ...
    'prepare_datasets.m', 'STEP 1 - DATASET PREPARATION'; ...
    'generate_noise.m', 'STEP 2 - NOISE GENERATION'; ...
    'run_baselines.m', 'STEP 3 - BASELINE EVALUATION'};

fprintf('\nStarting the complete baseline pipeline.\n');
for stageIndex = 1:size(stages, 1)
    didSucceed = run_project_stage(projectRoot, stages{stageIndex, 1}, ...
        stages{stageIndex, 2});
    if ~didSucceed
        fprintf(2, '\nPipeline stopped because a stage failed.\n');
        return;
    end
end

fprintf('\n[OK] Complete baseline pipeline finished successfully.\n');
end

function didSucceed = run_project_stage(projectRoot, scriptName, stageTitle)
%% Run one script and report success only after it returns without an error.
scriptPath = fullfile(projectRoot, 'src', scriptName);
fprintf('\n============================================\n');
fprintf('%s\n', stageTitle);
fprintf('============================================\n');

if ~isfile(scriptPath)
    fprintf(2, '[ERROR] Script not found: %s\n', scriptPath);
    didSucceed = false;
    return;
end

try
    run(scriptPath);
    fprintf('\n[OK] %s completed.\n', stageTitle);
    didSucceed = true;
catch exception
    fprintf(2, '\n[ERROR] %s failed.\n', stageTitle);
    fprintf(2, '%s\n', getReport(exception, 'basic', 'hyperlinks', 'off'));
    didSucceed = false;
end
end
