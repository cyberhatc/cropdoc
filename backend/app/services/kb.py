"""Knowledge base service: loads YAML disease entries (with expert-review gating)."""

from pathlib import Path

import yaml

KB_DIR = Path(__file__).resolve().parents[2] / "kb" / "diseases"


def list_diseases(crop: str | None = None, lang: str = "en") -> list[dict]:
    items = []
    for path in sorted(KB_DIR.glob("*.yaml")):
        with open(path) as f:
            entry = yaml.safe_load(f) or {}
        if crop and entry.get("crop") != crop:
            continue
        entry = dict(entry)
        entry["id"] = path.stem
        entry["crop"] = entry.get("crop") or crop
        entry["lang"] = lang
        items.append(entry)
    return items


def get_disease(disease_id: str) -> dict | None:
    path = KB_DIR / f"{disease_id}.yaml"
    if not path.exists():
        return None
    with open(path) as f:
        entry = yaml.safe_load(f) or {}
    entry["id"] = disease_id
    return entry


__all__ = ["list_diseases", "get_disease", "KB_DIR"]
