from fastapi import APIRouter, File, Form, HTTPException, UploadFile

from app.schemas.predict import PredictResponse
from app.services import detection

router = APIRouter(prefix="/api/v1", tags=["predict"])

MAX_IMAGE_BYTES = 10 * 1024 * 1024  # 10 MB


@router.post("/predict")
async def predict(
    image: UploadFile = File(...),
    crop: str | None = Form(default=None),
) -> PredictResponse:
    """Upload image (+ optional crop) -> top-k predictions, confidence, unsure flag, KB entry id."""
    if image.size > MAX_IMAGE_BYTES:
        raise HTTPException(status_code=413, detail="Image too large")

    image_bytes = await image.read()
    result = detection.predict(image_bytes, crop_hint=crop)
    return result


__all__ = ["router"]
