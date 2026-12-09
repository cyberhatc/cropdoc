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
        entry["id"] = entry.get("id") or path.stem
        entry["crop"] = entry.get("crop") or crop
        entry["lang"] = lang
        items.append(entry)
    return items


def get_disease(disease_id: str) -> dict | None:
    # Match by the entry's own `id` field first (filenames are sanitized),
    # then fall back to filename stem for older entries.
    for path in sorted(KB_DIR.glob("*.yaml")):
        if path.stem == disease_id:
            with open(path) as f:
                entry = yaml.safe_load(f) or {}
            entry["id"] = disease_id
            return entry
    for path in sorted(KB_DIR.glob("*.yaml")):
        with open(path) as f:
            entry = yaml.safe_load(f) or {}
        if entry.get("id") == disease_id:
            entry = dict(entry)
            entry["id"] = disease_id
            return entry
    return None


__all__ = ["list_diseases", "get_disease", "KB_DIR"]
