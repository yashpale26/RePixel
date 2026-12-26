import time
from pydantic import BaseModel
from fastapi import APIRouter, HTTPException
from data_engineering.noise_generator import apply_noise
from data_engineering.preprocessing import load_resized_rgb_array, save_rgb_array
from ml.evaluation import compute_metrics
from ml.inference import denoise_rgb_array
from services.storage_service import NOISY_DIR, RECON_DIR, find_image_path

router = APIRouter()


class NoisePreviewRequest(BaseModel):
    image_id: str
    noise_type: str = "gaussian"
    noise_level: float = 0.15


class DenoiseRequest(BaseModel):
    image_id: str
    reference_image_id: str | None = None
    apply_synthetic_noise: bool = False
    noise_type: str = "gaussian"
    noise_level: float = 0.15
    model_version: str = "dcae_v2"


@router.post("/preview-noise")
def preview_noise(req: NoisePreviewRequest):
    src = find_image_path(req.image_id)
    if not src:
        raise HTTPException(status_code=404, detail="Image not found.")

    clean_rgb = load_resized_rgb_array(src)
    noisy_rgb = apply_noise(clean_rgb, req.noise_type, req.noise_level, seed=42)
    noisy_name = f"{req.image_id}_{req.noise_type}.png"
    save_rgb_array(noisy_rgb, NOISY_DIR / noisy_name)

    return {
        "status": "success",
        "image_id": req.image_id,
        "noisy_image_url": f"/images/noisy/{noisy_name}",
        "noise_type": req.noise_type,
        "noise_level": req.noise_level,
    }


@router.post("/denoise")
def run_denoise(req: DenoiseRequest):
    start = time.perf_counter()
    src = find_image_path(req.image_id)
    if not src:
        raise HTTPException(status_code=404, detail="Image not found.")

    source_rgb = load_resized_rgb_array(src)
    if req.apply_synthetic_noise:
        noisy_rgb = apply_noise(source_rgb, req.noise_type, req.noise_level, seed=42)
        noisy_name = f"{req.image_id}_{req.noise_type}.png"
        save_rgb_array(noisy_rgb, NOISY_DIR / noisy_name)
        noisy_url = f"/images/noisy/{noisy_name}"
    else:
        noisy_rgb = source_rgb
        noisy_url = f"/images/uploaded/{src.name}"

    recon_rgb = denoise_rgb_array(noisy_rgb, model_version=req.model_version)
    recon_name = f"{req.image_id}_{req.model_version}_recon.png"
    save_rgb_array(recon_rgb, RECON_DIR / recon_name)

    ref_id = req.reference_image_id or req.image_id
    ref_path = find_image_path(ref_id)
    metrics = None
    if req.apply_synthetic_noise or (req.reference_image_id and ref_path):
        ref_rgb = load_resized_rgb_array(ref_path or src)
        metrics = compute_metrics(ref_rgb, recon_rgb)

    elapsed = round(time.perf_counter() - start, 3)
    return {
        "status": "success",
        "image_id": req.image_id,
        "original_image_url": f"/images/uploaded/{src.name}",
        "noisy_image_url": noisy_url,
        "reconstructed_image_url": f"/images/reconstructed/{recon_name}",
        "model_version": req.model_version,
        "processing_time": elapsed,
        "has_reference": metrics is not None,
        "metrics": metrics,
    }