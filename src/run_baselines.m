% RUN_BASELINES Evaluate the three fixed filters on all four noisy conditions.
% Clean controls are deliberately excluded from denoising metrics and summaries.

%% 1. INITIALIZATION
% Find project paths relative to this file so it works from any folder.
projectRoot = fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(projectRoot, 'src'));

%% 2. LOAD MANIFESTS AND SELECT THE NOISY CONDITIONS
datasetManifestPath = fullfile(projectRoot, 'results', 'tables', 'dataset_manifest.csv');
noiseManifestPath = fullfile(projectRoot, 'results', 'tables', 'noise_manifest.csv');
if ~isfile(datasetManifestPath) || ~isfile(noiseManifestPath)
    error('run_baselines:MissingManifest', ...
        'Run src/prepare_datasets.m and src/generate_noise.m first.');
end

datasetManifest = readtable(datasetManifestPath, 'TextType', 'string', ...
    'Delimiter', ',', 'VariableNamingRule', 'preserve');
noiseManifest = readtable(noiseManifestPath, 'TextType', 'string', ...
    'Delimiter', ',', 'VariableNamingRule', 'preserve');
noisyConditions = ["gauss_001", "gauss_003", "sp_005", "sp_015"];
noiseManifest = noiseManifest(ismember(noiseManifest.condition, noisyConditions), :);
noiseManifest = sortrows(noiseManifest, {'dataset', 'split', 'condition', 'image_id'});

if height(noiseManifest) ~= height(datasetManifest) * numel(noisyConditions)
    error('run_baselines:UnexpectedNoiseRows', ...
        'Expected four noisy-condition rows per selected clean image.');
end

%% 3. CONFIGURE THE BASELINE FILTERS
filterNames = ["mean", "gaussian", "median"];
meanKernel = ones(3, 3) / 9;
gaussianKernel = fspecial('gaussian', [3 3], 1);

%% 4. WARM UP FILTERS AND RUN THE BASELINE EVALUATION
% Warm up each implementation before collecting per-image timings.
firstNoisyPath = resolve_project_path(projectRoot, noiseManifest.saved_path(1));
firstNoisyImage = imread(firstNoisyPath);
validate_uint8_grayscale(firstNoisyImage, firstNoisyPath);
for filterIndex = 1:numel(filterNames)
    warmupImage = apply_filter(firstNoisyImage, filterNames(filterIndex), ...
        meanKernel, gaussianKernel);
    validate_output(warmupImage, firstNoisyImage);
end

expectedRows = height(noiseManifest) * numel(filterNames);
imageId = strings(expectedRows, 1);
dataset = strings(expectedRows, 1);
split = strings(expectedRows, 1);
condition = strings(expectedRows, 1);
filter = strings(expectedRows, 1);
MSE = zeros(expectedRows, 1);
PSNR = zeros(expectedRows, 1);
SSIM = zeros(expectedRows, 1);
runtime_sec = zeros(expectedRows, 1);
row = 0;
fprintf('Running mean, Gaussian, and median filters on %d noisy inputs...\n', ...
    height(noiseManifest));

for noiseIndex = 1:height(noiseManifest)
    cleanIndex = find(datasetManifest.image_id == noiseManifest.image_id(noiseIndex), 1);
    if isempty(cleanIndex)
        error('run_baselines:MissingCleanReference', ...
            'No clean manifest row for image_id %s.', noiseManifest.image_id(noiseIndex));
    end

    noisyPath = resolve_project_path(projectRoot, noiseManifest.saved_path(noiseIndex));
    cleanPath = resolve_project_path(projectRoot, datasetManifest.saved_path(cleanIndex));
    noisyImage = imread(noisyPath);
    cleanImage = imread(cleanPath);
    validate_uint8_grayscale(noisyImage, noisyPath);
    validate_uint8_grayscale(cleanImage, cleanPath);

    for filterIndex = 1:numel(filterNames)
        currentFilter = filterNames(filterIndex);
        timer = tic;
        restoredImage = apply_filter(noisyImage, currentFilter, meanKernel, gaussianKernel);
        elapsedSeconds = toc(timer);
        validate_output(restoredImage, noisyImage);
        [mseValue, psnrValue, ssimValue] = evaluate_metrics(cleanImage, restoredImage);

        row = row + 1;
        imageId(row) = noiseManifest.image_id(noiseIndex);
        dataset(row) = noiseManifest.dataset(noiseIndex);
        split(row) = noiseManifest.split(noiseIndex);
        condition(row) = noiseManifest.condition(noiseIndex);
        filter(row) = currentFilter;
        MSE(row) = mseValue;
        PSNR(row) = psnrValue;
        SSIM(row) = ssimValue;
        runtime_sec(row) = elapsedSeconds;
    end
end

%% 5. VALIDATE PER-IMAGE METRICS
perImage = table(imageId, dataset, split, condition, filter, MSE, PSNR, SSIM, runtime_sec, ...
    'VariableNames', {'image_id', 'dataset', 'split', 'condition', 'filter', ...
    'MSE', 'PSNR', 'SSIM', 'runtime_sec'});
if height(perImage) ~= expectedRows || any(isnan(perImage.MSE)) || ...
        any(isnan(perImage.PSNR)) || any(isnan(perImage.SSIM)) || ...
        any(isnan(perImage.runtime_sec))
    error('run_baselines:InvalidMetrics', ...
        'Baseline results contain missing or invalid metric values.');
end

%% 6. SAVE RESULTS WITH CALIBRATION AND TEST SUMMARIES SEPARATE
tablesFolder = fullfile(projectRoot, 'results', 'tables');
if ~isfolder(tablesFolder)
    mkdir(tablesFolder);
end
perImagePath = fullfile(tablesFolder, 'baseline_metrics_per_image.csv');
writetable(perImage, perImagePath);

calibrationMetrics = perImage(perImage.split == "calibration", :);
testMetrics = perImage(perImage.split == "test", :);
expectedCalibrationRows = 10 * numel(noisyConditions) * numel(filterNames);
expectedDiv2kTestRows = 40 * numel(noisyConditions) * numel(filterNames);
expectedXrayTestRows = 50 * numel(noisyConditions) * numel(filterNames);
if height(calibrationMetrics) ~= expectedCalibrationRows || ...
        sum(testMetrics.dataset == "DIV2K") ~= expectedDiv2kTestRows || ...
        sum(testMetrics.dataset == "ChestXRay2017") ~= expectedXrayTestRows || ...
        height(testMetrics) ~= expectedDiv2kTestRows + expectedXrayTestRows
    error('run_baselines:UnexpectedSplitCounts', ...
        'Expected 120 calibration rows and 1,080 final-test rows.');
end

testPerImagePath = fullfile(tablesFolder, 'baseline_metrics_test_per_image.csv');
calibrationPerImagePath = fullfile(tablesFolder, 'baseline_metrics_calibration_per_image.csv');
writetable(testMetrics, testPerImagePath);
writetable(calibrationMetrics, calibrationPerImagePath);

% The primary summary is final-test-only. Calibration statistics are written
% separately so they cannot be mistaken for held-out test results.
summary = summarize_results(testMetrics);
summaryPath = fullfile(tablesFolder, 'baseline_summary.csv');
writetable(summary, summaryPath);
calibrationSummary = summarize_results(calibrationMetrics);
calibrationSummaryPath = fullfile(tablesFolder, 'baseline_calibration_summary.csv');
writetable(calibrationSummary, calibrationSummaryPath);

fprintf(['Baseline evaluation complete: %d total per-image rows ' ...
    '(%d calibration, %d final test); %d test-summary and %d calibration-summary rows.\n'], ...
    height(perImage), height(calibrationMetrics), height(testMetrics), ...
    height(summary), height(calibrationSummary));
fprintf('Per-image metrics: %s\n', perImagePath);
fprintf('Test-only per-image metrics: %s\n', testPerImagePath);
fprintf('Calibration-only per-image metrics: %s\n', calibrationPerImagePath);
fprintf('Final-test summary: %s\n', summaryPath);
fprintf('Calibration summary: %s\n', calibrationSummaryPath);

%% Local helper functions
function output = apply_filter(input, filterName, meanKernel, gaussianKernel)
switch filterName
    case "mean"
        output = imfilter(input, meanKernel, 'replicate', 'same', 'conv');
    case "gaussian"
        output = imfilter(input, gaussianKernel, 'replicate', 'same', 'conv');
    case "median"
        padded = padarray(input, [1 1], 'replicate', 'both');
        filtered = medfilt2(padded, [3 3]);
        output = filtered(2:end-1, 2:end-1);
    otherwise
        error('run_baselines:UnknownFilter', 'Unknown filter name: %s', filterName);
end
end

function validate_uint8_grayscale(image, path)
if ~isa(image, 'uint8') || ~ismatrix(image) || ~isequal(size(image), [256 256])
    error('run_baselines:InvalidInputImage', ...
        'Expected uint8 grayscale 256-by-256 image at %s.', path);
end
end

function validate_output(output, input)
if ~isa(output, 'uint8') || ~ismatrix(output) || ~isequal(size(output), size(input))
    error('run_baselines:InvalidFilterOutput', ...
        'Every filter must produce uint8 grayscale output matching the input size.');
end
end

function fullPath = resolve_project_path(projectRoot, relativePath)
relativePath = replace(string(relativePath), '/', filesep);
fullPath = fullfile(projectRoot, char(relativePath));
if ~isfile(fullPath)
    error('run_baselines:MissingInputImage', 'Missing input image: %s', fullPath);
end
end

function summary = summarize_results(perImage)
groupVariables = {'dataset', 'split', 'condition', 'filter'};
groups = unique(perImage(:, groupVariables), 'rows', 'stable');
groupCount = height(groups);

dataset = strings(groupCount, 1);
split = strings(groupCount, 1);
condition = strings(groupCount, 1);
filter = strings(groupCount, 1);
mean_MSE = zeros(groupCount, 1);
std_MSE = zeros(groupCount, 1);
mean_PSNR = zeros(groupCount, 1);
std_PSNR = zeros(groupCount, 1);
mean_SSIM = zeros(groupCount, 1);
std_SSIM = zeros(groupCount, 1);
mean_runtime_sec = zeros(groupCount, 1);
std_runtime_sec = zeros(groupCount, 1);

for groupIndex = 1:groupCount
    mask = perImage.dataset == groups.dataset(groupIndex) & ...
        perImage.split == groups.split(groupIndex) & ...
        perImage.condition == groups.condition(groupIndex) & ...
        perImage.filter == groups.filter(groupIndex);
    dataset(groupIndex) = groups.dataset(groupIndex);
    split(groupIndex) = groups.split(groupIndex);
    condition(groupIndex) = groups.condition(groupIndex);
    filter(groupIndex) = groups.filter(groupIndex);
    mean_MSE(groupIndex) = mean(perImage.MSE(mask));
    std_MSE(groupIndex) = std(perImage.MSE(mask), 0);
    mean_PSNR(groupIndex) = mean(perImage.PSNR(mask));
    std_PSNR(groupIndex) = std(perImage.PSNR(mask), 0);
    mean_SSIM(groupIndex) = mean(perImage.SSIM(mask));
    std_SSIM(groupIndex) = std(perImage.SSIM(mask), 0);
    mean_runtime_sec(groupIndex) = mean(perImage.runtime_sec(mask));
    std_runtime_sec(groupIndex) = std(perImage.runtime_sec(mask), 0);
end

summary = table(dataset, split, condition, filter, mean_MSE, std_MSE, ...
    mean_PSNR, std_PSNR, mean_SSIM, std_SSIM, mean_runtime_sec, std_runtime_sec);
end
