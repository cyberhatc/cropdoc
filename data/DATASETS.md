# Dataset Sources & Licences — CropDoc

> Phase 1 deliverable: catalogue of datasets, licences, and notes.

## Planned sources

| Dataset | Type | Size (approx.) | Use | Licence |
|---|---|---|---|---|
| **PlantVillage** | Lab, plain background | ~54k images, 38 classes, 14 crops | Large base; pretraining | research-style / community |
| **PlantDoc** | Real field, web-scraped | ~2.6k images, 27 classes, 13 crops | Real-world fine-tuning + test | research-style |
| **PlantWild** | Real field, crowdsourced | v1: ~18.5k images, 89 classes (incl. healthy); v2: ~11.5k, 115 disease-only classes | Best in-the-wild coverage | research-style |
| **PlantSeg** | Segmentation masks | — | Phase B severity/segmentation | research-style |
| **Crop-specific Kaggle sets** | Mixed | varies | Crops relevant to target region | varies |
| **Own field photos** | Real field | as many as possible | Most valuable data | owner |
| **CropGuard bundled model** (not training data) | EfficientNet-B0 TFLite, 38-class PlantVillage | — | Currently shipped demo model (`mobile/assets/model.tflite`) | **MIT** (github.com/AshutoshGitMirror/plantdisease-cropguard); upstream training data = Kaggle `vipoooool/new-plant-diseases-dataset` — verify Kaggle terms before commercial use |

## Action items

- [ ] Download via Kaggle / Hugging Face / official GitHub repos.
- [ ] Record licence for each in this file.
- [ ] Build unified label map (`data/labels.json`) — normalise names across datasets
      (e.g. "Tomato leaf late blight" → `Tomato___Late_blight`).
- [ ] Deduplicate (perceptual hash); split by source/leaf, not randomly by image
      (train 70 / val 15 / test 15).
- [ ] Add "unknown / non-plant" class (COCO/ImageNet subsets, soil, hands, pots).
- [ ] Add plenty of healthy samples per crop.
