# AI375 Project Handoff for Taima Altalafha

**Project:** Adaptive Image Denoising Across Natural Scenes and Chest X-Rays  
**Course:** AI375 Digital Image Processing  
**Team:** Mohammad Imad Abdel Hafiz Al Doghim and Taima Altalafha

This document explains what is already implemented, where the data and results are stored, and what Taima should do next. Mohammad's dataset preparation, noise generation, and fixed-baseline evaluation are complete. Taima's adaptive method and threshold calibration are pending. Final testing, visual comparisons, analysis, report, and presentation are joint work.

## 1. Project overview

The project compares traditional fixed image filters with an adaptive filter-selection rule. The experiments add known synthetic noise to two types of images, restore them, and compare each restored image with its clean reference.

- **DIV2K validation images** provide natural scenes. Ten selected images are reserved for threshold calibration, and 40 different images are held out for testing.
- **ChestXRay2017 test images** provide chest radiographs. The selected 25 NORMAL and 25 PNEUMONIA images are all used for testing the cross-dataset transfer of a rule calibrated on DIV2K.

The fixed methods are a 3×3 mean filter, a 3×3 Gaussian filter with sigma 1, and a 3×3 median filter. The adaptive method will choose between the Gaussian and median filters based on the proposal's pixel-extreme ratio rule. Comparing the adaptive outputs with all three baselines shows whether selection improves restoration and how its behavior differs between natural images and X-rays.

## 2. Current project structure

```text
Dip/
├── RUN_PROJECT.m
├── dataset/                              # Original source datasets; read-only
│   ├── ChestXRay2017/
│   │   └── chest_xray/
│   │       ├── train/
│   │       │   ├── NORMAL/
│   │       │   └── PNEUMONIA/
│   │       └── test/
│   │           ├── NORMAL/
│   │           └── PNEUMONIA/
│   └── DIV2K_valid_HR/
├── data/                                 # Prepared experiment inputs
│   ├── clean/
│   │   ├── div2k_cal/
│   │   ├── div2k_test/
│   │   └── xray_test/
│   └── noisy/
├── src/                                  # MATLAB implementation
│   ├── prepare_datasets.m
│   ├── generate_noise.m
│   ├── run_baselines.m
│   └── evaluate_metrics.m
├── results/
│   ├── figures/                          # Intended for final comparison figures; empty now
│   └── tables/                           # Manifests and baseline CSV results
├── README.md
└── HANDOFF_TAIMA.md
```

### What each folder contains

- **`dataset/`** contains the original downloaded datasets. Treat it as read-only. Mohammad's scripts select from `dataset/DIV2K_valid_HR/` and `dataset/ChestXRay2017/chest_xray/test/{NORMAL,PNEUMONIA}/`.
- **`data/clean/`** contains the selected images after grayscale conversion, conversion to `uint8`, and resizing to 256×256. The DIV2K calibration and test splits are kept in separate folders.
- **`data/noisy/`** contains one clean control and four noisy PNGs for each selected clean image. The clean control is named with condition `clean` and is not a denoising result.
- **`results/tables/`** contains the dataset and noise manifests, per-image baseline measurements, and separate test and calibration summaries.
- **`results/figures/`** is reserved for side-by-side visual comparisons. It currently contains no figures.
- **`src/`** contains the four existing MATLAB files described below. Taima's adaptive implementation files do not exist yet.

`dataset/` is the original source; `data/` and `results/` are project outputs made by the scripts. Use the prepared inputs and manifests for Taima's work. Do not edit or delete the source dataset, prepared images, generated noise images, or Mohammad's existing baseline results.

## 3. Work Mohammad has completed

### MATLAB files

- **`src/prepare_datasets.m`** sorts source filenames, applies `rng(42)`, selects 50 DIV2K images (10 calibration and 40 test), and selects 25 X-rays from each test class. It converts selected images to 8-bit grayscale, resizes them to 256×256 with bicubic interpolation, saves lossless PNGs under `data/clean/`, and writes `dataset_manifest.csv`.
- **`src/generate_noise.m`** reads the prepared clean images, applies the fixed seed and deterministic image/condition order, writes the clean control and four noisy variants for every selected image under `data/noisy/`, and writes `noise_manifest.csv`.
- **`src/run_baselines.m`** excludes the clean control from denoising metrics. For each of the four noisy conditions it warms up and times each baseline filter, calculates metrics against the matching clean image, then writes all-split, test-only, and calibration-only per-image tables and separate summaries.
- **`src/evaluate_metrics.m`** checks that inputs are matching `uint8` grayscale images and returns MSE, PSNR, and SSIM.
- **`RUN_PROJECT.m`** opens a menu for the existing stages. It does not run experiments until a menu option is selected. Options 1–4 deliberately rerun a stage or the full pipeline and can overwrite matching generated files and CSVs.

### Verified source and output counts

The inspected source folders contain 100 DIV2K PNGs, 234 X-ray test NORMAL JPEGs, and 390 X-ray test PNEUMONIA JPEGs. The project outputs currently contain:

| Output | Verified count |
| --- | ---: |
| Clean DIV2K calibration images | 10 |
| Clean DIV2K test images | 40 |
| Clean X-ray test images | 50 (25 NORMAL, 25 PNEUMONIA) |
| Clean PNGs total | 100 |
| Files in `data/noisy/` | 500 (100 clean controls and 400 noisy images) |
| `dataset_manifest.csv` rows | 100 |
| `noise_manifest.csv` rows | 500 |
| `baseline_metrics_per_image.csv` rows | 1,200 (120 calibration, 1,080 test) |
| `baseline_metrics_calibration_per_image.csv` rows | 120 |
| `baseline_metrics_test_per_image.csv` rows | 1,080 (480 DIV2K, 600 X-rays) |
| `baseline_summary.csv` groups | 24, test split only |
| `baseline_calibration_summary.csv` groups | 12, calibration split only |

The current per-image baseline CSV has no blank MSE, PSNR, SSIM, or runtime entries. The full per-image file contains both splits, identified by its `split` column. The final-test summary and calibration summary are separate; do not combine their rows when reporting held-out results. These are baseline filter measurements, not adaptive-method calibration results.

### CSV files and their columns

| CSV file | Contents and columns |
| --- | --- |
| `dataset_manifest.csv` | One row per selected clean image. Columns: `image_id`, `dataset`, `split`, `class_label`, `original_relative_path`, `saved_path`. DIV2K `class_label` is blank. |
| `noise_manifest.csv` | One row per image and condition. Columns: `image_id`, `dataset`, `split`, `condition`, `saved_path`. |
| `baseline_metrics_per_image.csv` | All 1,200 baseline rows, with calibration and test separated by `split`. Columns: `image_id`, `dataset`, `split`, `condition`, `filter`, `MSE`, `PSNR`, `SSIM`, `runtime_sec`. |
| `baseline_metrics_calibration_per_image.csv` | The 120 DIV2K calibration baseline rows. Uses the same per-image columns. |
| `baseline_metrics_test_per_image.csv` | The 1,080 held-out test baseline rows. Uses the same per-image columns. |
| `baseline_summary.csv` | 24 held-out test groups, grouped by `dataset`, `split`, `condition`, and `filter`. Columns: `dataset`, `split`, `condition`, `filter`, `mean_MSE`, `std_MSE`, `mean_PSNR`, `std_PSNR`, `mean_SSIM`, `std_SSIM`, `mean_runtime_sec`, `std_runtime_sec`. It contains test rows only. |
| `baseline_calibration_summary.csv` | 12 calibration groups with the same columns. It is separate from the held-out test summary. |

## 4. Dataset and experimental setup

### Image selection and preparation

| Dataset | Source path | Available images inspected | Selected project images |
| --- | --- | ---: | --- |
| DIV2K validation HR | `dataset/DIV2K_valid_HR/` | 100 PNG | 10 calibration and 40 test |
| ChestXRay2017 test | `dataset/ChestXRay2017/chest_xray/test/NORMAL/` and `.../PNEUMONIA/` | 234 NORMAL and 390 PNEUMONIA JPEG | 25 NORMAL and 25 PNEUMONIA, all test |

The lists are sorted before deterministic selection with seed 42. Selected RGB images are converted to grayscale; already-grayscale images are kept grayscale. Every selected image is saved as a 256×256 `uint8` PNG. The 10 DIV2K calibration images must remain separate from the 40 DIV2K test images.

### Noise conditions

Four noisy versions and one clean control are generated per selected image:

| Condition | MATLAB noise setting |
| --- | --- |
| `clean` | No noise; control only |
| `gauss_001` | Zero-mean Gaussian noise, variance 0.01 on normalized [0,1] scale |
| `gauss_003` | Zero-mean Gaussian noise, variance 0.03 on normalized [0,1] scale |
| `sp_005` | Salt-and-pepper noise, density 0.05 |
| `sp_015` | Salt-and-pepper noise, density 0.15 |

The noisy files are lossless PNGs named `<image_id>_<condition>.png`. Baseline evaluation uses only `gauss_001`, `gauss_003`, `sp_005`, and `sp_015`; it does not treat filtering a clean control as denoising.

### Fixed baselines and measurements

The existing baseline settings are:

1. 3×3 mean filter.
2. 3×3 Gaussian filter with sigma 1.
3. 3×3 median filter.

All use replicate boundary handling. Mean and Gaussian use `imfilter`; the median implementation replicate-pads with `padarray`, applies `medfilt2`, and crops back to the original dimensions. The scripts use `immse`, `psnr`, and `ssim` for quality metrics and record filtering time in seconds. Each filter gets one warm-up pass before timing.

## 5. Taima's responsibilities

### Implement the proposal's adaptive rule

The approved proposal defines the starting rule using the fraction of pixels at exactly 0 or 255:

```text
extreme_ratio = count(noisy pixels equal to 0 or 255) / total pixel count
```

Compare this ratio with a threshold:

- If `extreme_ratio > threshold`, select the 3×3 median filter.
- Otherwise, select the 3×3 Gaussian filter with sigma 1.

The selector chooses between Gaussian and median. The 3×3 mean filter remains a fixed baseline for comparison. Apply the same filter sizes, Gaussian sigma, and replicate boundary handling used by Mohammad's baseline code.

The instructor's feedback asks the team to improve noise classification and strengthen the protocol, but it does not specify a replacement algorithm. An isolated-impulse ratio using a 3×3 median neighborhood was previously discussed as a possible revision. It is not the approved proposal rule and is not explicitly instructor-approved. Do not substitute it without team discussion and any needed instructor approval; if approved, document it as a revised method.

### Tune and freeze the threshold

1. Use only the 10 clean images in `data/clean/div2k_cal/` and their four noisy versions.
2. Evaluate candidate thresholds on all four noise conditions.
3. For each condition, calculate **filter-selection accuracy**: the percentage of calibration images for which the selected filter matches the expected filter.
4. The expected filter is median for `sp_005` and `sp_015`, and Gaussian for `gauss_001` and `gauss_003`.
5. Average the four condition-specific accuracy values and select the threshold with the highest average.
6. Record the candidate thresholds and selection results. The proposal does not specify a candidate range or step size, so choose and document them rather than presenting an unapproved range as a proposal requirement.
7. Save the chosen threshold and freeze it before test evaluation. Do not use test images to tune it, and do not change it after observing test results.

## 6. Methodology and preservation rules

- Do not replace the proposal's 0/255 pixel-extreme ratio rule with another classifier without team discussion and approval.
- Do not modify Mohammad's baseline scripts unless you find a genuine bug. Discuss it with Mohammad before changing the baseline implementation or parameters.
- Do not overwrite or edit the existing baseline CSV results.
- Keep calibration and held-out testing data separate in code, tables, and written results.
- Do not modify or delete files inside `dataset/`.
- Preserve the existing selected clean images, generated noisy images, manifests, four noise conditions, and baseline parameters.
- Avoid regenerating prepared data or noise because it already exists. The menu options can overwrite matching outputs when explicitly selected.
- Save Taima's MATLAB files and adaptive results separately from Mohammad's baseline files.
- Do not claim that an unverified dataset license has been confirmed. The proposal reports DIV2K academic research-use terms and CC BY 4.0 for ChestXRay2017, but no local license files were found in `dataset/`; verify against the original sources.

## 7. Joint work after calibration

After Taima records and freezes the threshold:

1. Run the adaptive method on all 40 DIV2K test images and 50 X-ray test images.
2. Use the exact noisy input files listed in `noise_manifest.csv`. Each baseline and adaptive method must receive the same noisy image for a given `image_id` and `condition`.
3. Compare the adaptive output with the matching clean reference and all three baseline methods using MSE, PSNR, SSIM, and runtime.
4. Keep calibration results out of held-out test summaries. The existing `baseline_summary.csv` is test-only; `baseline_calibration_summary.csv` is calibration-only.
5. Report filter-selection accuracy and a confusion matrix, as well as restoration metrics.
6. Create side-by-side figures showing clean, noisy, mean, Gaussian, median, and adaptive outputs. Include representative images from both datasets and several noise conditions.
7. Record wrong-selection cases, including cases where naturally dark X-ray backgrounds affect the rule. Include an observed wrong-selection example if one occurs. Report which fixed filter performs best if the adaptive rule offers little benefit.

**Mohammad's focus:** numerical metrics, result tables, and quantitative analysis.  
**Taima's focus:** visual comparisons and figures.  
**Both teammates:** analyze failure cases and differences between natural scenes and X-rays; complete final tables, figures, report, and presentation.

For the final analysis, compare paired per-image results and consider a paired test such as the Wilcoxon signed-rank test. An oracle upper bound may also be reported as the best-performing fixed baseline for each image; label it clearly as an upper bound.

## 8. How to run and continue

### Existing baseline run order

The current outputs are already present. To reproduce them intentionally, set MATLAB's Current Folder to the `Dip` root and run these scripts in order:

```matlab
run('src/prepare_datasets.m')
run('src/generate_noise.m')
run('src/run_baselines.m')
```

Alternatively, run `RUN_PROJECT` and select options 1, 2, and 3 in order, or select option 4 for the full pipeline. Option 5 exits. Do not rerun stages just to inspect the project; the scripts overwrite matching generated files and CSVs.

### Suggested new files for Taima

These files do not currently exist. Add them without changing Mohammad's baseline files:

```text
src/
├── adaptive_denoise.m          # Adaptive rule and required integration function
├── tune_threshold.m            # Calibration-only threshold search
└── run_adaptive.m              # Applies the frozen threshold to both test sets

results/tables/
├── adaptive_metrics_per_image.csv
└── adaptive_summary.csv
```

The established integration signature is:

```matlab
[denoised_img, chosen_filter, runtime] = adaptive_denoise(noisy_img, params)
```

Use a 256×256 `uint8` grayscale `noisy_img`. Let `params` contain the frozen threshold and documented settings. Return a same-size `uint8` grayscale image, a filter name (`gaussian` or `median` under the proposal rule), and a scalar runtime in seconds. The suggested `adaptive_filter.m` name is an alternative only if the MATLAB function name and all calls are changed consistently; keeping `adaptive_denoise.m` matches the existing interface.

### Read the manifests and pair images

From MATLAB with the current folder at the project root:

```matlab
projectRoot = pwd;
addpath(fullfile(projectRoot, 'src'));
datasetManifest = readtable(fullfile(projectRoot, 'results', 'tables', ...
    'dataset_manifest.csv'), 'TextType', 'string', ...
    'Delimiter', ',', 'VariableNamingRule', 'preserve');
noiseManifest = readtable(fullfile(projectRoot, 'results', 'tables', ...
    'noise_manifest.csv'), 'TextType', 'string', ...
    'Delimiter', ',', 'VariableNamingRule', 'preserve');

imageId = "DIV2K_0801";
condition = "gauss_001";
noiseRow = noiseManifest(noiseManifest.image_id == imageId & ...
    noiseManifest.condition == condition, :);
cleanRow = datasetManifest(datasetManifest.image_id == imageId, :);

noisyPath = fullfile(projectRoot, strrep(noiseRow.saved_path(1), '/', filesep));
cleanPath = fullfile(projectRoot, strrep(cleanRow.saved_path(1), '/', filesep));
noisyImage = imread(noisyPath);
cleanImage = imread(cleanPath);
```

For testing, read baseline rows from `baseline_metrics_test_per_image.csv`; for calibration-only baseline references, use `baseline_metrics_calibration_per_image.csv`. The full `baseline_metrics_per_image.csv` contains both splits, identified by `split`. To evaluate an adaptive result, call the existing metric function:

```matlab
[mseValue, psnrValue, ssimValue] = evaluate_metrics(cleanImage, denoisedImage);
```

The baseline CSVs store measurements, not restored baseline images. To create figures, apply the same baseline settings to each selected noisy input and keep Taima's adaptive images and CSVs in separate output files.

## 9. Current status and next steps

| Work item | Status | Owner |
| --- | --- | --- |
| Dataset preparation and deterministic selection | Completed | Mohammad |
| Noise generation | Completed | Mohammad |
| Three fixed baseline filters and metric evaluation | Completed | Mohammad |
| Adaptive filter-selection implementation | Pending | Taima |
| Threshold calibration on 10 DIV2K calibration images | Pending | Taima |
| Frozen adaptive evaluation on both test sets | Pending | Both |
| Adaptive result tables and final summary | Pending | Both |
| Side-by-side figures and failure analysis | Pending | Taima and both |
| Final report and presentation | Pending | Both |

Before beginning adaptive work, Taima should read this handoff, inspect the manifests, and create a separate Git branch for her implementation. Preserve the source dataset, prepared `data/` images, baseline scripts, and existing baseline CSVs while completing the remaining work.
