import numpy as np


def apply_noise(
        clean_rgb: np.ndarray,
        noise_type: str,
        noise_level: float,
        seed: int | None = None,
) -> np.ndarray:
    rng = np.random.default_rng(seed)
    img = np.clip(clean_rgb.astype(np.float32), 0.0, 1.0)
    level = float(np.clip(noise_level, 0.0, 1.0))

    if noise_type == "gaussian":
        sigma = level * 0.5
        noisy = img + rng.normal(0.0, sigma, size=img.shape).astype(np.float32)
        return np.clip(noisy, 0.0, 1.0)

    if noise_type == "salt_and_pepper":
        prob = level * 0.35
        mask = rng.random(size=img.shape[:2])
        noisy = img.copy()
        noisy[mask < prob / 2.0] = 0.0
        noisy[(mask >= prob / 2.0) & (mask < prob)] = 1.0
        return noisy

    if noise_type == "speckle":
        sigma = level * 0.8
        noisy = img + img * rng.normal(0.0, sigma, size=img.shape).astype(np.float32)
        return np.clip(noisy, 0.0, 1.0)

    raise ValueError(f"Unsupported noise_type: {noise_type}")