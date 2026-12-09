from fastapi import APIRouter, HTTPException

from app.services import detection
from app.services import kb

router = APIRouter(prefix="/api/v1", tags=["diseases"])


@router.get("/diseases")
def list_diseases(crop: str | None = None, lang: str = "en"):
    """List diseases (filter by crop, lang). Implemented via KB loader."""
    items = kb.list_diseases(crop=crop, lang=lang)
    return {"items": items}


@router.get("/diseases/{disease_id}")
def get_disease(disease_id: str) -> dict:
    """Full advice entry for a disease id (e.g. Tomato___Late_blight)."""
    entry = kb.get_disease(disease_id)
    if entry is None:
        raise HTTPException(status_code=404, detail="Disease not found")
    return entry


@router.get("/model/latest")
def model_latest() -> dict:
    """Current model version + download URL + checksum (Phase 5/7)."""
    return {
        "version": detection.MODEL_VERSION,
        "url": None,
        "sha256": None,
    }


__all__ = ["router"]
