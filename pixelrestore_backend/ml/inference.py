import numpy as np
from ml.model_loader import get_dcae_model


def denoise_rgb_array(noisy_rgb: np.ndarray, model_version: str = "dcae_v1") -> np.ndarray:
    model = get_dcae_model(model_version=model_version)
    batch = np.expand_dims(noisy_rgb.astype(np.float32), axis=0)
    pred = model.predict(batch, verbose=0)[0]
    return np.clip(pred, 0.0, 1.0)