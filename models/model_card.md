# Model Card — CropDoc bundled model (v2-efficientnetb0-38class)

## Model in the APK

- **File:** `mobile/assets/model.tflite` (8,201,972 bytes). Derived from
  CropGuard's MIT `b0_final.keras` by `ml/src/convert_cropguard.py`: the three
  Keras preprocessing layers (Rescaling → Normalization → Rescaling) are fused
  into one equivalent per-channel Rescaling, weights stored fp16, compute fp32,
  **builtin ops only** (no Flex/SELECT_TF_OPS — the upstream `b0.tflite` needs
  Flex and fails in `tflite_flutter`). Verified numerically equivalent to the
  Keras original (max prob diff ≈ 1e-3) and fp16-vs-fp32 top-1 identical on
  spot-check images.
- **Architecture:** EfficientNet-B0 (ImageNet pretrained, fine-tuned) — Keras 3.
- **Classes:** 38 PlantVillage classes, 14 crops (Apple, Blueberry, Cherry, Corn,
  Grape, Orange, Peach, Pepper Bell, Potato, Raspberry, Soybean, Squash,
  Strawberry, Tomato). Order in `mobile/assets/Labels.txt` = model output order.
- **Input:** `[1, 224, 224, 3]` float32, NHWC, **raw pixels [0, 255]** — the
  model's built-in Rescaling+Normalization layers expect unscaled input.
  (Any external $(x-127.5)/127.5$ or ImageNet `preprocess_input` scaling
  double-processes and destroys accuracy — upstream "Key Fix".)
- **Output:** `[1, 38]` softmax probabilities. App abstains ("I'm not sure")
  when top confidence < 0.40.
- **On-device runtime:** `tflite_flutter` 0.12.1, offline (see
  `mobile/lib/services/detection_service.dart`).
- **Advice source:** `mobile/assets/disease_management.json` (bundled, same repo),
  mirrored into `kb/diseases/*.yaml` (33 generated entries marked
  `TODO: expert review`; 5 pre-existing richer entries kept).

## Source & licence

- Model + management data: **CropGuard** —
  https://github.com/AshutoshGitMirror/plantdisease-cropguard — **MIT licence**
  (repo `LICENSE`). Attribution included here and in `data/DATASETS.md`.
- Training data (upstream): New Plant Diseases Dataset (augmented PlantVillage,
  Kaggle `vipoooool/new-plant-diseases-dataset`) — check Kaggle dataset terms
  before commercial use.

## Reported upstream metrics (lab validation, augmented PlantVillage)

- Top-1 **98.00%**, Top-5 99.96%, macro-F1 0.980 (val 17,572 images).
- Worst class: Tomato Target Spot (F1 89.3%); 5 classes < 95% F1 (all tomato).
- Full per-class report: upstream `models/b0_report.json`.

## Our verification (this repo)

- Shape/dtype parsed from the TFLite flatbuffer: in `[1,224,224,3]`, out `[1,38]`.
- Conversion equivalence vs Keras original: max softmax diff ≈ 1e-3 (fp16);
  fp32→fp16 re-export kept identical top-1 on all spot-check images.
- Emulator spot-checks on Wikimedia Commons field photos (on-device results,
  bilinear resize matching training-time preprocessing):

  | Photo (ground truth) | On-device prediction | Verdict |
  |---|---|---|
  | Tomato late blight | Tomato Late blight 91.9% (87.5% nearest, earlier) | ✅ |
  | Squash powdery mildew | Squash Powdery mildew 86.9% | ✅ |
  | Grape black rot | Grape Black rot 54.8% | ✅ |
  | Corn common rust (Puccinia sorghi) | Corn Gray leaf spot 99.9% | ⚠️ crop right, disease wrong |
  | Apple scab (branch w/ berries) | Strawberry Leaf scorch (Python interp.) | ❌ field photo |

  → **3/4 exact on the final build, 1/4 crop-correct.** Lab accuracy (98%) does
  **not** transfer fully to cluttered field photos (spec §2.1) — collect field
  data (Phase 1/3) and fine-tune before claiming field accuracy.

## Limitations

- Lab (plain-background) training data; cluttered field photos degrade results.
- 14 crops only; no "unknown/non-plant" class in-bundle (confidence abstention
  at < 0.40 is the fallback — tune on a held-out field set before release).
- Advice entries generated from the MIT management file are **not yet
  expert-reviewed** (`TODO: expert review` in KB YAMLs).

## Version history

- v0.1.0: stub (no model).
- v1-demo-15class: borrowed 15-class model (licence unknown) — replaced.
- v2-efficientnetb0-38class: CropGuard MIT EfficientNet-B0, 38 classes.
