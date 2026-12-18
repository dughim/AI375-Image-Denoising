%% 1. INITIALIZATION
% Find the project from this file so it works from any MATLAB current folder.
projectRoot = fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(projectRoot, 'src'));

datasetRoot = fullfile(projectRoot, 'dataset');
div2kSource = fullfile(datasetRoot, 'DIV2K_valid_HR');
xrayRoot = fullfile(datasetRoot, 'ChestXRay2017', 'chest_xray', 'test');
normalSource = fullfile(xrayRoot, 'NORMAL');
pneumoniaSource = fullfile(xrayRoot, 'PNEUMONIA');

%% 2. CHECK SOURCE FOLDERS AND LIST IMAGES
requiredFolders = {div2kSource, normalSource, pneumoniaSource};
for folderIndex = 1:numel(requiredFolders)
    if ~isfolder(requiredFolders{folderIndex})
        error('prepare_datasets:MissingSourceFolder', ...
            'Required source folder was not found: %s', requiredFolders{folderIndex});
    end
end

div2kFiles = list_image_files(div2kSource, {'.png'});
normalFiles = list_image_files(normalSource, {'.jpg', '.jpeg'});
pneumoniaFiles = list_image_files(pneumoniaSource, {'.jpg', '.jpeg'});

%% 3. CONFIGURATION AND DETERMINISTIC SELECTION
if numel(div2kFiles) < 50
    error('prepare_datasets:NotEnoughDIV2K', ...
        'Found %d DIV2K PNG images; 50 are required.', numel(div2kFiles));
end
if numel(normalFiles) < 25 || numel(pneumoniaFiles) < 25
    error('prepare_datasets:NotEnoughXrays', ...
        'Need at least 25 images in each X-ray class; found %d NORMAL and %d PNEUMONIA.', ...
        numel(normalFiles), numel(pneumoniaFiles));
end


rng(42);
div2kSelection = div2kFiles(randperm(numel(div2kFiles), 50));
normalSelection = normalFiles(randperm(numel(normalFiles), 25));
pneumoniaSelection = pneumoniaFiles(randperm(numel(pneumoniaFiles), 25));

cleanFolders = { ...
    fullfile(projectRoot, 'data', 'clean', 'div2k_cal'), ...
    fullfile(projectRoot, 'data', 'clean', 'div2k_test'), ...
    fullfile(projectRoot, 'data', 'clean', 'xray_test'), ...
    fullfile(projectRoot, 'data', 'noisy'), ...
    fullfile(projectRoot, 'results', 'tables'), ...
    fullfile(projectRoot, 'results', 'figures')};
for folderIndex = 1:numel(cleanFolders)
    ensure_folder(cleanFolders{folderIndex});
end

%% 4. PREPROCESS SELECTED IMAGES
fprintf('Preparing 10 DIV2K calibration images and 40 DIV2K test images...\n');
rowCount = 100;
imageId = strings(rowCount, 1);
dataset = strings(rowCount, 1);
split = strings(rowCount, 1);
classLabel = strings(rowCount, 1);
originalRelativePath = strings(rowCount, 1);
savedPath = strings(rowCount, 1);
row = 0;

for imageIndex = 1:numel(div2kSelection)
    sourcePath = div2kSelection{imageIndex};
    [~, baseName] = fileparts(sourcePath);
    currentId = "DIV2K_" + string(baseName);
    if imageIndex <= 10
        currentSplit = "calibration";
        cleanFolder = fullfile(projectRoot, 'data', 'clean', 'div2k_cal');
    else
        currentSplit = "test";
        cleanFolder = fullfile(projectRoot, 'data', 'clean', 'div2k_test');
    end
    row = row + 1;
    cleanImage = preprocess_image(sourcePath);
    outputPath = fullfile(cleanFolder, char(currentId + ".png"));
    imwrite(cleanImage, outputPath, 'png');
    imageId(row) = currentId;
    dataset(row) = "DIV2K";
    split(row) = currentSplit;
    classLabel(row) = "";
    originalRelativePath(row) = relative_path(sourcePath, projectRoot);
    savedPath(row) = relative_path(outputPath, projectRoot);
end

fprintf('Preparing 25 NORMAL and 25 PNEUMONIA test images...\n');
for imageIndex = 1:numel(normalSelection)
    sourcePath = normalSelection{imageIndex};
    [~, baseName] = fileparts(sourcePath);
    currentId = "XRAY_NORMAL_" + string(baseName);
    row = row + 1;
    cleanImage = preprocess_image(sourcePath);
    outputPath = fullfile(projectRoot, 'data', 'clean', 'xray_test', char(currentId + ".png"));
    imwrite(cleanImage, outputPath, 'png');
    imageId(row) = currentId;
    dataset(row) = "ChestXRay2017";
    split(row) = "test";
    classLabel(row) = "NORMAL";
    originalRelativePath(row) = relative_path(sourcePath, projectRoot);
    savedPath(row) = relative_path(outputPath, projectRoot);
end

for imageIndex = 1:numel(pneumoniaSelection)
    sourcePath = pneumoniaSelection{imageIndex};
    [~, baseName] = fileparts(sourcePath);
    currentId = "XRAY_PNEUMONIA_" + string(baseName);
    row = row + 1;
    cleanImage = preprocess_image(sourcePath);
    outputPath = fullfile(projectRoot, 'data', 'clean', 'xray_test', char(currentId + ".png"));
    imwrite(cleanImage, outputPath, 'png');
    imageId(row) = currentId;
    dataset(row) = "ChestXRay2017";
    split(row) = "test";
    classLabel(row) = "PNEUMONIA";
    originalRelativePath(row) = relative_path(sourcePath, projectRoot);
    savedPath(row) = relative_path(outputPath, projectRoot);
end

%% 5. SAVE THE DATASET MANIFEST
manifest = table(imageId, dataset, split, classLabel, originalRelativePath, savedPath, ...
    'VariableNames', {'image_id', 'dataset', 'split', 'class_label', ...
    'original_relative_path', 'saved_path'});
manifestPath = fullfile(projectRoot, 'results', 'tables', 'dataset_manifest.csv');
writetable(manifest, manifestPath);

%% 6. VALIDATE SPLIT COUNTS
if height(manifest) ~= rowCount || sum(manifest.split == "calibration") ~= 10 || ...
        sum(manifest.dataset == "DIV2K" & manifest.split == "test") ~= 40 || ...
        sum(manifest.dataset == "ChestXRay2017") ~= 50 || ...
        sum(manifest.class_label == "NORMAL") ~= 25 || ...
        sum(manifest.class_label == "PNEUMONIA") ~= 25
    error('prepare_datasets:SelectionCountMismatch', ...
        'Selected-image counts do not match the required 10/40/25/25 split.');
end

%% 7. SUMMARY
fprintf('Dataset preparation complete.\n');
fprintf('DIV2K calibration: %d; DIV2K test: %d.\n', ...
    sum(manifest.dataset == "DIV2K" & manifest.split == "calibration"), ...
    sum(manifest.dataset == "DIV2K" & manifest.split == "test"));
fprintf('X-ray test: %d (NORMAL %d, PNEUMONIA %d).\n', ...
    sum(manifest.dataset == "ChestXRay2017"), ...
    sum(manifest.class_label == "NORMAL"), ...
    sum(manifest.class_label == "PNEUMONIA"));
fprintf('Manifest: %s\n', manifestPath);

%% Local helper functions
function image = preprocess_image(sourcePath)
[image, colorMap] = imread(sourcePath);
if ~isempty(colorMap)
    image = ind2rgb(image, colorMap);
end

if ndims(image) == 3
    if size(image, 3) ~= 3
        error('prepare_datasets:UnsupportedChannels', ...
            'Expected a grayscale image or 3-channel RGB image: %s', sourcePath);
    end
    image = rgb2gray(image);
elseif ~ismatrix(image)
    error('prepare_datasets:UnsupportedImageDimensions', ...
        'Expected a 2-D grayscale or 3-channel RGB image: %s', sourcePath);
end

if ~isa(image, 'uint8')
    if isfloat(image) && (any(image(:) < 0) || any(image(:) > 1))
        error('prepare_datasets:UnsupportedFloatRange', ...
            'Floating-point image values must lie in [0, 1]: %s', sourcePath);
    end
    image = im2uint8(image);
end

image = imresize(image, [256 256], 'bicubic');
if ~isa(image, 'uint8')
    image = im2uint8(image);
end
if ~isequal(size(image), [256 256])
    error('prepare_datasets:InvalidPreparedDimensions', ...
        'Preprocessing did not produce a 256-by-256 image: %s', sourcePath);
end
end

function files = list_image_files(folderPath, allowedExtensions)
listing = dir(folderPath);
names = {};
for listingIndex = 1:numel(listing)
    if listing(listingIndex).isdir
        continue;
    end
    fileName = listing(listingIndex).name;
    if strcmp(fileName, '.DS_Store') || startsWith(fileName, '._')
        continue;
    end
    [~, ~, extension] = fileparts(fileName);
    if any(strcmpi(extension, allowedExtensions))
        names{end + 1} = fileName; %#ok<AGROW>
    end
end
names = sort(names);
files = cell(size(names));
for nameIndex = 1:numel(names)
    files{nameIndex} = fullfile(folderPath, names{nameIndex});
end
end

function ensure_folder(folderPath)
if ~isfolder(folderPath)
    [ok, message] = mkdir(folderPath);
    if ~ok
        error('prepare_datasets:CreateFolderFailed', ...
            'Could not create folder %s: %s', folderPath, message);
    end
end
end

function path = relative_path(fullPath, rootPath)
prefix = [rootPath filesep];
if ~startsWith(fullPath, prefix, 'IgnoreCase', true)
    error('prepare_datasets:PathOutsideProject', ...
        'Expected a project-relative path, received: %s', fullPath);
end
path = string(fullPath(numel(prefix) + 1:end));
path = replace(path, '\', '/');
end
