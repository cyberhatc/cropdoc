# Model Card v1 — CropDoc

> Updated after Phase 3: Grad-CAM + TFLite export implemented.

## Model

- **Architecture:** MobileNetV3-Large (ImageNet pretrained) — on-device candidate.
- **Task:** Image classification (`crop___disease`).
- **Input:** 224×224 RGB, ImageNet normalization.
- **Export:** PyTorch → ONNX → TFLite (fp16; int8 pending representative dataset).

## Metrics (to be filled after Phase 2 training + Phase 3 eval)

- Top-1 / top-3, macro-F1, per-class, ECE after temperature scaling.
- Field-test set held out — lab accuracy not final.

## Limitations

- Lab-trained model; field accuracy expected lower; honest reporting required.

## Version history

- v0.1.0: stub.
- v1.0.0: Phase 3 export implementation (pending trained weights).
