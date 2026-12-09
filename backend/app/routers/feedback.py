from fastapi import APIRouter

from pydantic import BaseModel

from app.db import database
from app.db import models as db_models

router = APIRouter(prefix="/api/v1", tags=["feedback"])


class FeedbackRequest(BaseModel):
    scan_id: str
    is_correct: bool
    correct_label: str | None = None
    comment: str | None = None


@router.post("/feedback")
def receive_feedback(feedback: FeedbackRequest):
    """Persist feedback -> review queue (Phase 5)."""
    db = database.SessionLocal()
    try:
        fb = db_models.Feedback(
            scan_id=feedback.scan_id,
            is_correct=feedback.is_correct,
            correct_label=feedback.correct_label,
            comment=feedback.comment,
        )
        db.add(fb)
        db.commit()
        db.refresh(fb)
        return {"status": "received", "feedback_id": fb.id}
    finally:
        db.close()


__all__ = ["router"]
