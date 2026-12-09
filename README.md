# CropDoc — Crop Disease Detector

AI-assisted crop disease detection for farmers: snap a photo of a sick leaf → get the disease, confidence, and treatment advice, in the farmer's language, even offline.

> Built phase by phase per [`crop-disease-detector-spec.md`](./crop-disease-detector-spec.md).

## Status

| Phase | Scope | Status |
|---|---|---|
| 0 | Setup — repo structure, README, venv, Flutter scaffold, CI | ✅ Done |
| 1 | Data — datasets, labels, dedup, splits, EDA | 🟡 Partial — `labels.json`, `DATASETS.md`, EDA stub done; dataset download pending |
| 2 | Baseline model — MobileNetV3, eval, model card v0 | 🟡 Train loop implemented; real training pending dataset + GPU |
| 3 | Improve model — domain adapt, export TFLite, Grad-CAM | 🟡 Grad-CAM + TFLite export implemented (int8 pending representative dataset) |
| 4 | Knowledge base — YAML entries, translations, validation | 🟡 Partial — 8 disease entries + en/hi/kn translations (all `TODO: expert review`) |
| 5 | Backend — FastAPI, DB, feedback, tests | 🟡 Endpoints scaffolded (health/predict/diseases/model/feedback); DB wiring + hardening pending |
| 6 | Mobile app — screens, camera, TFLite, history, TTS | 🟡 Screens + services + widgets + result wiring done; TFLite/TTS/sqflite/l10n impl pending |
| 7 | Integration & polish | ⬜ |
| 8 | Field testing & release | ⬜ |

## Quick start (Phase 0)

```bash
# Backend
cd backend
python -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt

# Run
uvicorn app.main:app --reload

# Mobile
cd mobile
flutter pub get
flutter run
```

## Design principles

- On-device inference (TFLite) → works offline; server re-check only when online + consented.
- Predictions are probabilities, not diagnoses → show confidence + "I'm not sure" handling.
- All treatment advice comes from a curated, source-cited knowledge base — never from an LLM that invents doses.
- Mandatory disclaimer: *"This is an AI-assisted suggestion, not a guaranteed diagnosis."*

## Tech stack

See [spec — Section 3](./crop-disease-detector-spec.md#3-recommended-tech-stack).
