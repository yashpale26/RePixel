from pathlib import Path
import uuid

BASE_DIR = Path(__file__).resolve().parent.parent
UPLOAD_DIR = BASE_DIR / "uploaded_images"
NOISY_DIR = BASE_DIR / "noisy_images"
RECON_DIR = BASE_DIR / "reconstructed_images"

for d in (UPLOAD_DIR, NOISY_DIR, RECON_DIR):
    d.mkdir(parents=True, exist_ok=True)


def new_image_id() -> str:
    return f"img_{uuid.uuid4().hex[:12]}"


def find_image_path(image_id: str) -> Path | None:
    for folder in (UPLOAD_DIR, NOISY_DIR):
        for ext in (".jpg", ".jpeg", ".png"):
            candidate = folder / f"{image_id}{ext}"
            if candidate.exists():
                return candidate
    return None