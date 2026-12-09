"""CropDoc dataset loading: unified label map + source-based train/val/test splits."""

import json
import os
from pathlib import Path

import yaml

REPO_ROOT = Path(__file__).resolve().parents[2]
LABELS_PATH = REPO_ROOT / "data" / "labels.json"
SPLITS_ROOT = REPO_ROOT / "data" / "splits"


def load_label_map(path: str | os.PathLike = LABELS_PATH) -> dict:
    with open(path) as f:
        return json.load(f)["label_map"]


def label_id_to_name(label_id: str) -> str:
    return label_id.split("___")[-1].replace("_", " ")


def name_to_label_id(crop: str, disease: str) -> str:
    return f"{crop}___{disease.replace(' ', '_')}"


def build_split_manifest(
    source_field: str = "source",
    splits: dict[str, float] = {"train": 0.70, "val": 0.15, "test": 0.15},
) -> dict:
    """Placeholder: reads a source->list mapping and assigns splits by source."""
    raise NotImplementedError("Implement after Phase 1 dataset download.")


def save_split_manifest(manifest: dict, out_path: str | os.PathLike = SPLITS_ROOT / "manifest.json") -> None:
    out_path = Path(out_path)
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_text(json.dumps(manifest, indent=2))


def load_kb_entry(yaml_path: str | os.PathLike) -> dict:
    with open(yaml_path) as f:
        return yaml.safe_load(f)


__all__ = [
    "LABELS_PATH",
    "SPLITS_ROOT",
    "load_label_map",
    "label_id_to_name",
    "name_to_label_id",
    "build_split_manifest",
    "save_split_manifest",
    "load_kb_entry",
]
