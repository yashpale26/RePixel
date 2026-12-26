import json
from pathlib import Path
from tensorflow.keras import models
from ml.autoencoder import (
    ResidualScaleLayer,
    ResidualSubtractClipLayer,
    build_dcae,
    compile_dcae,
)

_MODEL_CACHE: dict[str, object] = {}
_CUSTOM_OBJECTS = {
    "ResidualScaleLayer": ResidualScaleLayer,
    "ResidualSubtractClipLayer": ResidualSubtractClipLayer,
}


def get_dcae_model(model_version: str = "dcae_v2", models_dir: Path = Path("models")):
    cache_key = str((models_dir / f"{model_version}.keras").resolve())
    if cache_key in _MODEL_CACHE:
        return _MODEL_CACHE[cache_key]

    config_path = models_dir / "model_config.json"
    latent_dim = 128
    weights_name = f"{model_version}.keras"

    if config_path.exists() and config_path.stat().st_size > 0:
        cfg = json.loads(config_path.read_text(encoding="utf-8"))
        if cfg.get("model_version") == model_version:
            latent_dim = int(cfg.get("latent_dim", latent_dim))
            weights_name = cfg.get("weights_file", weights_name)

    weights_path = models_dir / weights_name
    if weights_path.exists():
        print(f"[RePixel ML] Loaded trained weights: {weights_path}")
        model = models.load_model(
            weights_path,
            compile=False,
            custom_objects=_CUSTOM_OBJECTS,
            safe_mode=False,
        )
    else:
        print(
            f"[RePixel ML] WARNING: {weights_path} not found! "
            f"Using UNTRAINED DCAE (latent_dim={latent_dim})."
        )
        model = compile_dcae(build_dcae(latent_dim=latent_dim))

    _MODEL_CACHE[cache_key] = model
    return model