"""Database models: scans, feedback, diseases, model_versions (Phase 5)."""

from sqlalchemy import Boolean, DateTime, Float, Integer, String

from sqlalchemy.orm import declarative_base

Base = declarative_base()


class Scan(Base):
    __tablename__ = "scans"

    id = Integer(primary_key=True)
    created_at = DateTime()
    image_path = String
    top_label = String
    confidence = Float
    model_version = String
    crop_hint = String
    consent = Boolean


class Feedback(Base):
    __tablename__ = "feedback"

    id = Integer(primary_key=True)
    scan_id = String
    is_correct = Boolean
    correct_label = String
    comment = String
    created_at = DateTime()
