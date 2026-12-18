%% 1. INITIALIZATION
% Find project paths relative to this script, not MATLAB's current folder.
projectRoot = fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(projectRoot, 'src'));

%% 2. LOAD THE SELECTED CLEAN IMAGES
datasetManifestPath = fullfile(projectRoot, 'results', 'tables', 'dataset_manifest.csv');
if ~isfile(datasetManifestPath)
    error('generate_noise:MissingDatasetManifest', ...
        'Run src/prepare_datasets.m first. Missing: %s', datasetManifestPath);
end
datasetManifest = readtable(datasetManifestPath, 'TextType', 'string', ...
    'Delimiter', ',', 'VariableNamingRule', 'preserve');
if isempty(datasetManifest) || height(datasetManifest) ~= 100
    error('generate_noise:UnexpectedDatasetManifest', ...
        'Expected 100 selected images in %s.', datasetManifestPath);
end
datasetManifest = sortrows(datasetManifest, {'dataset', 'split', 'image_id'});

noisyFolder = fullfile(projectRoot, 'data', 'noisy');
if ~isfolder(noisyFolder)
    mkdir(noisyFolder);
end

%% 3. CONFIGURE NOISE CONDITIONS
conditions = ["clean", "gauss_001", "gauss_003", "sp_005", "sp_015"];
noiseRowCount = height(datasetManifest) * numel(conditions);
imageId = strings(noiseRowCount, 1);
dataset = strings(noiseRowCount, 1);
split = strings(noiseRowCount, 1);
condition = strings(noiseRowCount, 1);
savedPath = strings(noiseRowCount, 1);

%% 4. GENERATE CLEAN CONTROLS AND NOISY IMAGES
% The sorted image order and fixed condition order make RNG consumption repeatable.
rng(42);
row = 0;
fprintf('Generating five outputs for each of %d selected clean images...\n', ...
    height(datasetManifest));
for imageIndex = 1:height(datasetManifest)
    cleanPath = resolve_project_path(projectRoot, datasetManifest.saved_path(imageIndex));
    cleanImage = imread(cleanPath);
    validate_uint8_grayscale(cleanImage, cleanPath);

    for conditionIndex = 1:numel(conditions)
        currentCondition = conditions(conditionIndex);
        switch currentCondition
            case "clean"
                noisyImage = cleanImage;
            case "gauss_001"
                noisyImage = imnoise(cleanImage, 'gaussian', 0, 0.01);
            case "gauss_003"
                noisyImage = imnoise(cleanImage, 'gaussian', 0, 0.03);
            case "sp_005"
                noisyImage = imnoise(cleanImage, 'salt & pepper', 0.05);
            case "sp_015"
                noisyImage = imnoise(cleanImage, 'salt & pepper', 0.15);
            otherwise
                error('generate_noise:UnknownCondition', ...
                    'Unrecognized noise condition: %s', currentCondition);
        end

        validate_uint8_grayscale(noisyImage, char(currentCondition));
        currentName = datasetManifest.image_id(imageIndex) + "_" + currentCondition + ".png";
        outputPath = fullfile(noisyFolder, char(currentName));
        imwrite(noisyImage, outputPath, 'png');

        row = row + 1;
        imageId(row) = datasetManifest.image_id(imageIndex);
        dataset(row) = datasetManifest.dataset(imageIndex);
        split(row) = datasetManifest.split(imageIndex);
        condition(row) = currentCondition;
        savedPath(row) = relative_path(outputPath, projectRoot);
    end
end

%% 5. SAVE AND VALIDATE THE NOISE MANIFEST
noiseManifest = table(imageId, dataset, split, condition, savedPath, ...
    'VariableNames', {'image_id', 'dataset', 'split', 'condition', 'saved_path'});
noiseManifestPath = fullfile(projectRoot, 'results', 'tables', 'noise_manifest.csv');
writetable(noiseManifest, noiseManifestPath);

if height(noiseManifest) ~= 500 || sum(noiseManifest.condition == "clean") ~= 100 || ...
        sum(noiseManifest.condition ~= "clean") ~= 400
    error('generate_noise:UnexpectedNoiseCount', ...
        'Expected 500 files: 100 clean controls and 400 noisy images.');
end
fprintf('Noise generation complete: %d total files, %d noisy files, %d clean controls.\n', ...
    height(noiseManifest), sum(noiseManifest.condition ~= "clean"), ...
    sum(noiseManifest.condition == "clean"));
fprintf('Noise manifest: %s\n', noiseManifestPath);

%% Local helper functions
function validate_uint8_grayscale(image, path)
if ~isa(image, 'uint8') || ~ismatrix(image) || ~isequal(size(image), [256 256])
    error('generate_noise:InvalidImage', ...
        'Expected uint8 grayscale 256-by-256 image at %s.', path);
end
end

function fullPath = resolve_project_path(projectRoot, relativePath)
relativePath = replace(string(relativePath), '/', filesep);
fullPath = fullfile(projectRoot, char(relativePath));
if ~isfile(fullPath)
    error('generate_noise:MissingInputImage', 'Missing clean image: %s', fullPath);
end
end

function path = relative_path(fullPath, rootPath)
prefix = [rootPath filesep];
if ~startsWith(fullPath, prefix, 'IgnoreCase', true)
    error('generate_noise:PathOutsideProject', ...
        'Expected a project-relative path, received: %s', fullPath);
end
path = string(fullPath(numel(prefix) + 1:end));
path = replace(path, '\', '/');
end
