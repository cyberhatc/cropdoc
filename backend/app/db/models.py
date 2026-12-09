"""Database models: scans, feedback, diseases, model_versions (Phase 5)."""

from sqlalchemy import Boolean, Column, DateTime, Float, Integer, String
from sqlalchemy.orm import declarative_base

Base = declarative_base()


class Scan(Base):
    __tablename__ = "scans"

    id = Column(Integer, primary_key=True)
    created_at = Column(DateTime)
    image_path = Column(String)
    top_label = Column(String)
    confidence = Column(Float)
    model_version = Column(String)
    crop_hint = Column(String)
    consent = Column(Boolean)


class Feedback(Base):
    __tablename__ = "feedback"

    id = Column(Integer, primary_key=True)
    scan_id = Column(String)
    is_correct = Column(Boolean)
    correct_label = Column(String)
    comment = Column(String)
    created_at = Column(DateTime)
