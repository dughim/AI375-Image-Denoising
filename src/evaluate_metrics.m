function [mse_val, psnr_val, ssim_val] = evaluate_metrics(clean_img, restored_img)
% EVALUATE_METRICS Return MSE, PSNR, and SSIM for matching uint8 grayscale images.

%% 1. VALIDATE INPUT IMAGES
if ~isa(clean_img, 'uint8') || ~isa(restored_img, 'uint8')
    error('evaluate_metrics:ExpectedUint8', ...
        'Both input images must be uint8.');
end
if ~ismatrix(clean_img) || ~ismatrix(restored_img)
    error('evaluate_metrics:ExpectedGrayscale', ...
        'Both input images must be 2-D grayscale images.');
end
if ~isequal(size(clean_img), size(restored_img))
    error('evaluate_metrics:DimensionMismatch', ...
        'Clean and restored images must have matching dimensions.');
end

%% 2. CALCULATE IMAGE-QUALITY METRICS
mse_val = immse(restored_img, clean_img);
psnr_val = psnr(restored_img, clean_img);
ssim_val = ssim(restored_img, clean_img);
end
