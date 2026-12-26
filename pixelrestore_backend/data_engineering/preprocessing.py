from pathlib import Path
import numpy as np
from PIL import Image

TARGET_SIZE = (128, 128)
ALLOWED_EXTENSIONS = {".jpg", ".jpeg", ".png"}
MAX_BYTES = 15 * 1024 * 1024


def validate_and_inspect_image(file_path: Path) -> dict:
    ext = file_path.suffix.lower()
    if ext not in ALLOWED_EXTENSIONS:
        raise ValueError(f"Unsupported image format: {ext}")
    size_bytes = file_path.stat().st_size
    if size_bytes == 0 or size_bytes > MAX_BYTES:
        raise ValueError("Invalid image file size.")
    with Image.open(file_path) as img:
        rgb = img.convert("RGB")
        width, height = rgb.size
        return {
            "width": width,
            "height": height,
            "channels": 3,
            "format": ext.lstrip("."),
            "size_bytes": size_bytes,
        }


def load_resized_rgb_array(image_path: Path, size: tuple[int, int] = TARGET_SIZE) -> np.ndarray:
    with Image.open(image_path) as img:
        rgb = img.convert("RGB").resize(size, Image.Resampling.BILINEAR)
        return np.asarray(rgb, dtype=np.float32) / 255.0


def save_rgb_array(array: np.ndarray, output_path: Path) -> None:
    clipped = np.clip(array, 0.0, 1.0)
    uint8_img = (clipped * 255.0).round().astype(np.uint8)
    Image.fromarray(uint8_img, mode="RGB").save(output_path)