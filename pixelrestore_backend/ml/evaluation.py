import numpy as np
from skimage.metrics import peak_signal_noise_ratio, structural_similarity


def compute_metrics(reference_rgb: np.ndarray, candidate_rgb: np.ndarray) -> dict:
    ref = np.clip(reference_rgb.astype(np.float64), 0.0, 1.0)
    cand = np.clip(candidate_rgb.astype(np.float64), 0.0, 1.0)
    mse = float(np.mean((ref - cand) ** 2))
    psnr = float(peak_signal_noise_ratio(ref, cand, data_range=1.0))
    ssim = float(structural_similarity(ref, cand, channel_axis=-1, data_range=1.0))
    return {"mse": round(mse, 6), "psnr": round(psnr, 2), "ssim": round(ssim, 4)}