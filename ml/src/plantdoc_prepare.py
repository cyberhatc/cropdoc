"""Prepare real-field PlantDoc data for CropDoc domain adaptation.

Source: HuggingFace `agyaatcoder/PlantDoc` (CC-BY-4.0; official PlantDoc
(Singh et al., CoDS-COMAD 2020, pratikkayal/PlantDoc-Dataset, CC-BY-4.0)).

Steps (real data only, no synthetic generation):
  * map PlantDoc leaf categories -> CropDoc 38-class ids
    ("X leaf" = healthy X, per official PlantDoc folder naming)
  * crop the largest annotated leaf bbox (PlantDoc classification protocol)
  * drop the 2-image spider-mites class (too few to split honestly)
  * exact-duplicate removal by MD5 of file bytes
  * stratified train/val/frozen-test split (seed 42); test set is written
    to a manifest and must not be trained on.
Outputs images under ~/plantdoc_data/crops/<split>/<label_id>/ and prints counts.
"""
import collections
import hashlib
import io
import json
import random
from pathlib import Path

import pandas as pd
from PIL import Image

SRC_FILES = [
    "/home/mike/plantdoc_data/train-00000-of-00002.parquet",
    "/home/mike/plantdoc_data/train-00001-of-00002.parquet",
    "/home/mike/plantdoc_data/test-00000-of-00001.parquet",
]
OUT = Path("/home/mike/plantdoc_data/crops")

MAP = {
    "Apple Scab Leaf": "Apple___Apple_scab",
    "Apple rust leaf": "Apple___Cedar_apple_rust",
    "Apple leaf": "Apple___healthy",
    "Bell_pepper leaf spot": "Pepper,_bell___Bacterial_spot",
    "Bell_pepper leaf": "Pepper,_bell___healthy",
    "Blueberry leaf": "Blueberry___healthy",
    "Cherry leaf": "Cherry_(including_sour)___healthy",
    "Corn Gray leaf spot": "Corn_(maize)___Cercospora_leaf_spot Gray_leaf_spot",
    "Corn rust leaf": "Corn_(maize)___Common_rust_",
    "Corn leaf blight": "Corn_(maize)___Northern_Leaf_Blight",
    "Peach leaf": "Peach___healthy",
    "Potato leaf early blight": "Potato___Early_blight",
    "Potato leaf late blight": "Potato___Late_blight",
    "Potato leaf": "Potato___healthy",
    "Raspberry leaf": "Raspberry___healthy",
    "Soyabean leaf": "Soybean___healthy",
    "Squash Powdery mildew leaf": "Squash___Powdery_mildew",
    "Strawberry leaf": "Strawberry___healthy",
    "Tomato Early blight leaf": "Tomato___Early_blight",
    "Tomato Septoria leaf spot": "Tomato___Septoria_leaf_spot",
    "Tomato leaf bacterial spot": "Tomato___Bacterial_spot",
    "Tomato leaf late blight": "Tomato___Late_blight",
    "Tomato leaf mosaic virus": "Tomato___Tomato_mosaic_virus",
    "Tomato leaf yellow virus": "Tomato___Tomato_Yellow_Leaf_Curl_Virus",
    "Tomato leaf": "Tomato___healthy",
    "Tomato mold leaf": "Tomato___Leaf_Mold",
    "grape leaf black rot": "Grape___Black_rot",
    "grape leaf": "Grape___healthy",
    # dropped: "Tomato two spotted spider mites leaf" (2 images)
}

rows = []
seen_hashes = set()
for f in SRC_FILES:
    df = pd.read_parquet(f)
    for _, r in df.iterrows():
        objs = r["objects"]
        cats = [str(c) for c in objs["category"]]
        if not cats:
            continue
        cat = collections.Counter(cats).most_common(1)[0][0]
        if cat not in MAP:
            continue
        label = MAP[cat]
        # largest bbox by area
        boxes = objs["bbox"]
        areas = objs["area"]
        bi = int(max(range(len(areas)), key=lambda i: float(areas[i])))
        x, y, w, h = [float(v) for v in boxes[bi]]
        raw = r["image"]["bytes"]
        hsh = hashlib.md5(raw).hexdigest()
        rows.append({"label": label, "hash": hsh, "bytes": raw, "box": (x, y, w, h), "image_id": int(r["image_id"])})

# dedupe exact duplicates (keep first)
deduped, seen = [], set()
for row in rows:
    if row["hash"] in seen:
        continue
    seen.add(row["hash"])
    deduped.append(row)
print(f"images: {len(rows)} -> deduped {len(deduped)}")

# stratified split 75/10/15, seed 42
rng = random.Random(42)
by_label = collections.defaultdict(list)
for row in deduped:
    by_label[row["label"]].append(row)

manifest = {"seed": 42, "source": "agyaatcoder/PlantDoc (PlantDoc, CC-BY-4.0)", "splits": {}}
counts = {}
for label, items in sorted(by_label.items()):
    rng.shuffle(items)
    n = len(items)
    n_test = max(1, round(n * 0.15)) if n >= 7 else 0
    n_val = max(1, round(n * 0.10)) if n >= 10 else 0
    parts = {"test": items[:n_test], "val": items[n_test:n_test + n_val], "train": items[n_test + n_val:]}
    counts[label] = {k: len(v) for k, v in parts.items()}
    for split, part in parts.items():
        d = OUT / split / label
        d.mkdir(parents=True, exist_ok=True)
        names = []
        for i, row in enumerate(part):
            im = Image.open(io.BytesIO(row["bytes"])).convert("RGB")
            x, y, w, h = row["box"]
            crop = im.crop((int(x), int(y), int(x + w), int(y + h)))
            p = d / f"{row['image_id']}_{i}.jpg"
            crop.save(p, quality=92)
            names.append(p.name)
        manifest["splits"].setdefault(split, {})[label] = names

print(json.dumps(counts, indent=0))
total = {s: sum(c[s] for c in counts.values()) for s in ("train", "val", "test")}
print("TOTALS:", total, "classes:", len(counts))
(OUT / "manifest.json").write_text(json.dumps(manifest, indent=1)[:2000] + "\n(command was truncated in stdout; full manifest write below)\n")
man_path = Path("/home/mike/Desktop/mikedevil/alldown/opensource/CropDoc/data/splits/plantdoc_manifest.json")
man_path.parent.mkdir(parents=True, exist_ok=True)
man_path.write_text(json.dumps(manifest, indent=1))
print("manifest ->", man_path)
