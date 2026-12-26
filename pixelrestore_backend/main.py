from dotenv import load_dotenv
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from fastapi.staticfiles import StaticFiles
from api.assistant_routes import router as assistant_router
from api.denoise_routes import router as denoise_router
from api.upload_routes import router as upload_router
from services.storage_service import NOISY_DIR, RECON_DIR, UPLOAD_DIR

load_dotenv()

app = FastAPI(title="RePixel Backend", version="1.0.0")
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)

app.mount("/images/uploaded", StaticFiles(directory=str(UPLOAD_DIR)), name="uploaded")
app.mount("/images/noisy", StaticFiles(directory=str(NOISY_DIR)), name="noisy")
app.mount("/images/reconstructed", StaticFiles(directory=str(RECON_DIR)), name="reconstructed")

app.include_router(upload_router)
app.include_router(denoise_router)
app.include_router(assistant_router)


@app.get("/health")
def health():
    return {"status": "ok"}