from pathlib import Path
from fastapi import APIRouter, File, HTTPException, UploadFile
from data_engineering.preprocessing import validate_and_inspect_image
from services.storage_service import UPLOAD_DIR, new_image_id

router = APIRouter()


@router.post("/upload-image")
async def upload_image(file: UploadFile = File(...)):
    ext = Path(file.filename or "upload.jpg").suffix.lower() or ".jpg"
    image_id = new_image_id()
    dest = UPLOAD_DIR / f"{image_id}{ext}"

    content = await file.read()
    dest.write_bytes(content)

    try:
        meta = validate_and_inspect_image(dest)
    except ValueError as exc:
        dest.unlink(missing_ok=True)
        raise HTTPException(status_code=400, detail=str(exc))

    return {
        "status": "success",
        "image_id": image_id,
        "file_name": file.filename or dest.name,
        "image_url": f"/images/uploaded/{dest.name}",
        **meta,
    }