"""Database: SQLAlchemy engine + session (SQLite for dev, PostgreSQL for prod)."""

import os

from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker

DATABASE_URL = os.environ.get("DATABASE_URL", "sqlite:///./data/cropdoc.db")

_is_sqlite = DATABASE_URL.startswith("sqlite")
if _is_sqlite:
    _db_dir = os.path.dirname(DATABASE_URL.split("///")[-1])
    if _db_dir:
        os.makedirs(_db_dir, exist_ok=True)

engine = create_engine(
    DATABASE_URL,
    connect_args={"check_same_thread": False} if _is_sqlite else {},
)

SessionLocal = sessionmaker(bind=engine, autoflush=False, expire_on_commit=False)


def init_db() -> None:
    """Create tables if they do not exist (dev convenience; use Alembic in prod)."""
    from app.db.models import Base

    Base.metadata.create_all(bind=engine)


def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()


__all__ = ["engine", "SessionLocal", "get_db", "init_db", "DATABASE_URL"]
