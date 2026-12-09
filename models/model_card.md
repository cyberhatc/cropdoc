# Model Card — CropDoc bundled model (v1-demo-15class)

## Model in the APK

- **File:** `mobile/assets/model.tflite` (2,095,532 bytes)
- **Input:** `[1, 224, 224, 3]` float32, NHWC, normalized `(pixel - 127.5) / 127.5`
  (verified by parsing the TFLite flatbuffer tensor shapes).
- **Output:** `[1, 15]` — 15 classes (Pepper Bell / Potato / Tomato subsets of
  PlantVillage), label order in `mobile/assets/Labels.txt`.
- **Task:** Image classification (`crop___disease`, e.g. `Tomato___Late_blight`).
- **On-device runtime:** `tflite_flutter` 0.12.1 (see `mobile/lib/services/detection_service.dart`).
- App abstains ("I'm not sure") when top confidence < 0.40.

## Source & licence — read this

- Downloaded from the public GitHub repo
  `sanjaioffi/Plant-Disease-Detection-Flutter-TFLITE` (`assets/model.tflite`).
- **That repo specifies no licence** (no LICENSE file) — licence is therefore
  **unknown / all rights reserved by its author**. This copy is a demo asset for
  testing the scan flow; **do not ship commercially** until replaced by a model
  trained under `ml/` from properly licensed data (PlantVillage/PlantDoc/PlantWild —
  see `data/DATASETS.md`).

## Metrics

- Not yet evaluated by us on a held-out field set. Lab-trained subset models
  typically drop sharply on real farm photos — treat predictions as a demo
  suggestion, not a diagnosis. The app shows confidence + disclaimer on every result.

## Limitations

- 3 crops only (Pepper Bell, Potato, Tomato); lab (plain-background) training data.
- Non-plant / other-crop photos may still get a confident wrong label above 0.40.

## Version history

- v0.1.0: stub (no model).
- v1-demo-15class: borrowed 15-class TFLite above (licence unknown, demo only).
