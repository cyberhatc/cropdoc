from fastapi import APIRouter

from app.services import detection

router = APIRouter(prefix="/api/v1", tags=["model"])


@router.get("/model/latest")
def model_latest() -> dict:
    """Current model version + download URL + checksum (Phase 5/7)."""
    return {
        "version": detection.MODEL_VERSION,
        "url": None,
        "sha256": None,
    }


__all__ = ["router"]
