# CropDoc — Crop Disease Detector (Project Spec for OpenCode)

> **Goal:** A farmer takes a photo of a sick plant/leaf → the app tells them **what disease it is**, **how confident it is**, and gives **clear advice + treatment/prevention plan** — in their own language, even **offline**.
>
> **Instruction to OpenCode:** Build this project phase by phase (see Section 14). Finish and test each phase before the next. Ask before changing the tech stack. Never fake model outputs — if the model is not trained yet, use a clearly labelled stub.

---

## 1. Core Features

### 1.1 Must-have (MVP)
1. **Photo capture / upload** — camera or gallery, with an on-screen framing guide ("fill the frame with one affected leaf, good light, no blur").
2. **Disease detection** — returns top-3 predictions (crop + disease) with confidence %.
3. **Healthy / Unknown handling** — if confidence is low or the image is not a plant, say *"I'm not sure"* instead of guessing.
4. **Advice & prescription card** per disease: symptoms, cause, organic treatment, chemical treatment, prevention, when to call an expert.
5. **Offline mode** — model runs on-device (TFLite); advice database bundled in the app.
6. **Scan history** — saved locally with photo, date, result, and notes.
7. **Multi-language UI** — English, Hindi, Kannada (add more later via JSON translation files).

### 1.2 Should-have (v2)
- Crop selector before scanning (improves accuracy by restricting classes).
- Grad-CAM heatmap showing *where* the model looked (builds trust, helps debugging).
- Voice read-out of advice (text-to-speech) for low-literacy users.
- Weather-aware advice (humidity/rain raises fungal risk) via a free weather API.
- Export/share a PDF report of the diagnosis.
- Feedback button: "Was this correct?" + optional correct label → feeds retraining queue.

### 1.3 Nice-to-have (v3)
- Pest/insect detection and nutrient-deficiency detection.
- Severity estimation (% of leaf area affected via segmentation).
- Community map of outbreaks (anonymised, opt-in).
- Chat assistant (RAG over the knowledge base) for follow-up questions.
- Local agri-store / KVK (Krishi Vigyan Kendra) finder.

---

## 2. Important Reality Checks (read before building)

1. **Lab datasets do not equal field accuracy.** PlantVillage (~54k images, 38 classes) was photographed on plain backgrounds in a lab. Models hit ~99% on it but drop badly on real farm photos. So the training data **must** mix in real-field images (PlantDoc, PlantWild, own collected photos).
2. **The model gives a probability, not a diagnosis.** The UI must show confidence and a disclaimer, and recommend confirming with a local agriculture officer for serious/uncertain cases.
3. **Prescriptions must come from a curated, verified knowledge base** (ICAR / state agriculture university / FAO / university extension guides) — **never** from a free-running LLM that can hallucinate pesticide names or doses. An LLM may only *rephrase/translate* verified entries.
4. **Chemical advice is safety-critical.** Always show: active ingredient (not just brand), label-dose warning ("follow the product label and local regulations"), protective gear, pre-harvest interval, and an organic/cultural alternative first. Do not include banned/restricted pesticides for the user's country.
5. **Disclaimer is mandatory** on result screen and in onboarding.

---

## 3. Recommended Tech Stack

| Layer | Choice | Why |
|---|---|---|
| Mobile app | **Flutter** (Android first, iOS later) | One codebase, good camera + TFLite support |
| On-device inference | **TensorFlow Lite** (`tflite_flutter`) — fallback: ONNX Runtime Mobile | Fast, offline, small |
| Model training | **Python + PyTorch + timm** (export → ONNX → TFLite) | Best pretrained backbones, easy fine-tuning |
| Backend API | **FastAPI** (Python) | Same language as ML, async, auto docs |
| Server inference | PyTorch/ONNX Runtime inside FastAPI | For larger model / heavier checks |
| Database (server) | **PostgreSQL** (SQLite for dev) | Feedback, scan logs, KB content |
| Database (app) | **SQLite** (`drift` or `sqflite`) | Local history + offline KB |
| Knowledge base | JSON/YAML files → loaded into DB | Version-controlled, reviewable by experts |
| Experiment tracking | **Weights & Biases** or MLflow | Compare training runs |
| Deployment | Docker + docker-compose; backend on Render/Railway/VPS | Simple |
| CI | GitHub Actions (lint, tests, build) | |

> Also build a simple **web version** (React or Streamlit) as an optional demo front-end for judges/users without the app.

---

## 4. System Architecture

```
┌────────────────────────┐
│     Flutter App        │
│  Camera → preprocess   │
│  TFLite model (offline)│──┐
│  Local SQLite + KB     │  │ if online & user allows:
└──────────┬─────────────┘  │ send image for server re-check + feedback
           │                │
           ▼                ▼
   Advice engine      ┌──────────────────┐     ┌────────────────┐
   (KB lookup by      │ FastAPI backend  │────▶│ PostgreSQL     │
    class label)      │ /predict /kb     │     │ scans,feedback │
                      │ /feedback        │     └────────────────┘
                      └─────────┬────────┘
                                ▼
                      ┌──────────────────┐
                      │ ML pipeline      │
                      │ train → eval →   │
                      │ export → version │
                      └──────────────────┘
```

**Flow:** photo → quality check (blur/brightness) → resize/normalise → model → softmax → confidence/OOD check → map class → KB entry → result screen.

---

## 5. Machine Learning Plan

### 5.1 Task framing
- **Phase A (MVP): Image classification** — one label per image, `crop___disease` (e.g. `Tomato___Late_blight`, `Apple___healthy`).
- **Phase B: Object detection / segmentation** (YOLOv8/YOLO11-nano or U-Net) — for multiple leaves per photo and severity %. Only after Phase A works.

### 5.2 Datasets (collect, merge, clean)

| Dataset | Type | Size (approx.) | Use |
|---|---|---|---|
| **PlantVillage** | Lab, plain background | ~54k images, 38 classes, 14 crops | Large base; good for pretraining, **not enough alone** |
| **PlantDoc** | Real field, web-scraped | ~2.6k images, 27 classes, 13 crops | Real-world fine-tuning + test |
| **PlantWild** | Real field, crowdsourced | v1: ~18.5k images, 89 classes (incl. healthy); v2: ~11.5k, 115 disease-only classes | Best in-the-wild coverage |
| **PlantSeg** | Segmentation masks | — | Phase B severity/segmentation |
| Crop-specific Kaggle sets (cassava, rice, wheat, sugarcane, cotton, maize, etc.) | Mixed | varies | Add crops relevant to your region |
| **Your own photos** | Real field | as many as possible | Most valuable data; collect from farms, KVKs, friends/family farms |

**Action items**
- Download via Kaggle / Hugging Face / official GitHub repos; **record licence for each** in `data/DATASETS.md`.
- Build a **unified label map** (`labels.json`) — normalise names across datasets (e.g. "Tomato leaf late blight" → `Tomato___Late_blight`).
- **Deduplicate** (perceptual hash) — PlantVillage has near-duplicate images from the same leaf; if duplicates leak across train/test the accuracy is fake.
- **Split by source/leaf, not randomly by image**: train 70 / val 15 / test 15. Keep **PlantDoc test set and a field-only test set held out and untouched** for the final honest evaluation.
- Add a **"not a plant / background / unknown"** class using random non-plant images (COCO/ImageNet subsets, soil, hands, pots) so the app can reject bad photos.
- Add plenty of **healthy** samples per crop.

### 5.3 Class imbalance
- Use class-weighted loss or weighted sampler; also try focal loss.
- Cap very large classes; oversample rare ones with augmentation.
- Report **per-class** metrics, not just overall accuracy.

### 5.4 Preprocessing & Augmentation
- Resize to **224×224** (MobileNet/EfficientNet-B0) or 256–300 for larger models; normalise with ImageNet mean/std.
- Augmentations (use `albumentations`): random resized crop, flips, rotation ±30°, brightness/contrast/hue jitter, Gaussian blur, noise, **random background replacement / cutout / mixup / cutmix**, shadows, JPEG compression.
- **Key trick:** heavy "real-world" augmentation on PlantVillage so the model stops relying on the plain background.
- No augmentation on val/test except resize + normalise.

### 5.5 Model choices (train several, compare)

| Model | Params | Role |
|---|---|---|
| **MobileNetV3-Large** | ~5M | On-device candidate (fast, small) |
| **EfficientNet-B0 / EfficientNetV2-S** | 5–21M | Accuracy/size balance |
| **ConvNeXt-Tiny / ViT-Small / DeiT-S** | 28M+ | Server-side, higher accuracy |
| **Ensemble / distillation** | — | Train big model → distil into MobileNet for the phone |

Use **ImageNet-pretrained weights** via `timm`. Start with the smallest model — if it hits the target, ship it.

### 5.6 Training recipe
1. **Stage 1 – warm-up:** freeze backbone, train classifier head (3–5 epochs, lr 1e-3).
2. **Stage 2 – fine-tune:** unfreeze all, lr 1e-4 → 1e-5 with cosine decay, AdamW, weight decay 1e-2, label smoothing 0.1.
3. **Stage 3 – domain adaptation:** continue fine-tuning on the real-field mix (PlantDoc + PlantWild + own photos), lower LR, to close the lab→field gap.
4. Mixed precision (AMP), batch size 32–64, early stopping on validation macro-F1, 30–60 epochs total.
5. Fix random seeds; log everything (config, git commit, dataset version).
6. Run on Google Colab / Kaggle GPU (free tiers are enough for MobileNet/EfficientNet-B0).

### 5.7 Evaluation (what "good" means)
- **Metrics:** top-1 & top-3 accuracy, **macro-F1**, per-class precision/recall, confusion matrix.
- Evaluate **separately** on: (a) lab test, (b) field test (PlantDoc/PlantWild/own). The field score is the number that matters. Expect a drop vs lab; report both honestly.
- **Target (MVP):** field macro-F1 as high as achievable; set realistic goals after the first baseline — do not promise 99% for field photos.
- Check **confusable pairs** (e.g. early vs late blight, different leaf spots) and add data/advice "look-alike" warnings for them.
- **Calibration:** apply temperature scaling so 80% confidence really means ~80% correct. Report ECE.
- **Robustness tests:** blur, low light, partial leaf, cluttered background, different phone cameras.

### 5.8 Unknown / out-of-distribution handling
- Reject when max softmax < threshold (tune on validation) **or** entropy is high.
- Optional: energy-based OOD score or Mahalanobis distance on embeddings.
- Show: *"Not sure. Retake the photo closer to one leaf in good light, or consult an agriculture officer."*

### 5.9 Explainability
- Generate **Grad-CAM** overlay (server side first; on-device later) and show "Highlighted area = what the model looked at." Use it during development to confirm the model focuses on lesions, not background.

### 5.10 Export & optimisation
- Export best model: PyTorch → **ONNX** → **TFLite** (float16 or int8 post-training quantisation with a representative dataset).
- Check accuracy drop after quantisation (should be small); target model size **< 20 MB**, inference **< 300 ms** on a mid-range Android phone.
- Save `model_vX.tflite`, `labels.json`, `model_card.md` (data, metrics, limits) in `models/`.
- Version models (`v1`, `v2`…) and let the app check for updates when online.

### 5.11 Continuous improvement loop
Feedback from app → review queue (human/expert verifies labels) → add to dataset → retrain → evaluate against frozen test set → release new version only if it beats the old one.

---

## 6. Knowledge Base: Advice & Prescription

Create `kb/diseases/<crop>___<disease>.yaml` — one file per class. **Every entry must cite a source and have a `reviewed_by` / `last_reviewed` field.**

```yaml
id: Tomato___Late_blight
crop: Tomato
disease_name: Late blight
type: fungal-like (oomycete)        # fungal | bacterial | viral | pest | nutrient | abiotic
severity_default: high
symptoms:
  - Water-soaked dark patches on leaves that turn brown
  - White fuzzy growth under leaves in humid weather
  - Firm brown rot on fruit
cause_and_spread: >
  Spreads by wind/rain splash in cool, humid weather.
look_alikes: [Tomato___Early_blight]   # shown as "Could also be..."
immediate_actions:
  - Remove and destroy infected plants/leaves (do not compost)
  - Avoid overhead watering; water at the base in the morning
organic_options:
  - ...
chemical_options:                     # active ingredients only; no brand promotion
  - active_ingredient: ...
    note: "Follow the product label for dose and interval. Use gloves/mask."
    pre_harvest_interval: "see label"
prevention:
  - Use resistant varieties
  - Crop rotation (2–3 years)
  - Good spacing and airflow
when_to_seek_expert: "If more than ~25% of plants affected or spreading fast."
sources:
  - name: ...
    url: ...
last_reviewed: YYYY-MM-DD
reviewed_by: ...
translations: {hi: ..., kn: ...}
```

**Rules for OpenCode**
- Fill entries from **reliable extension sources** (ICAR, state agriculture universities, TNAU Agritech Portal, FAO, university IPM guides). Where unsure, leave a `TODO: expert review` rather than inventing.
- App must show **"Verified by"/source** under the advice.
- Provide three advice levels: **Organic/cultural → Biological → Chemical (last resort)**.
- Add a **"Get local help"** button: Kisan Call Centre (India helpline 1800-180-1551 — verify it is still current before shipping) and nearest KVK.
- Optional **RAG chatbot** (v3): embed KB files in a vector DB (Chroma/FAISS) and let an LLM answer *only from retrieved KB text*, with citations; refuse when KB has no answer.

---

## 7. App UI/UX Design

**Design principles:** big buttons, minimal text, icons + voice, works in sunlight (high contrast), usable by first-time smartphone users, one-handed use.

### Screens
1. **Splash / Language select** — choose English / हिन्दी / ಕನ್ನಡ.
2. **Onboarding (3 cards)** — "Take a clear photo", "Get diagnosis", "Follow the treatment" + disclaimer acceptance.
3. **Home**
   - Big centre button **"Scan Plant"** (camera icon)
   - Secondary: "Upload from gallery", "My History", "Crop Guide"
   - Small banner: offline/online status
4. **Camera screen** — live viewfinder with a leaf-shaped guide overlay, tips ("Hold 15–20 cm away, one leaf, daylight"), live blur/light warning, optional crop dropdown.
5. **Analysing** — short animation + "Analysing leaf…"
6. **Result screen**
   - Photo thumbnail (tap → Grad-CAM view)
   - **Disease name** (large), crop, **confidence bar** (green/amber/red)
   - Severity chip (Low/Medium/High)
   - "Could also be…" top-2/3 alternatives
   - Tabs/accordion: **What it is · What to do now · Treatment (Organic / Chemical) · Prevention · Get help**
   - Buttons: 🔊 Read aloud · Save · Share PDF · "Wrong result? Tell us"
   - Disclaimer footer
7. **Unsure result** — friendly message + retake tips instead of a disease.
8. **History** — list/grid of past scans, filter by crop/date, tap to reopen.
9. **Crop Guide / Library** — browse all diseases per crop offline.
10. **Settings** — language, text size, offline data/model update, data-sharing consent, about + model version + disclaimer.

**Visual style:** nature-green primary (#2E7D32), warm accent (#F9A825), white/off-white background, rounded cards, large icons; light + dark theme; accessible text sizes (min 16 sp).

---

## 8. Backend API (FastAPI)

| Method | Endpoint | Purpose |
|---|---|---|
| POST | `/api/v1/predict` | Upload image (+ optional `crop`), returns top-k predictions, confidence, unsure flag, KB entry id |
| GET | `/api/v1/diseases` | List diseases (filter by crop, lang) |
| GET | `/api/v1/diseases/{id}` | Full advice entry |
| POST | `/api/v1/feedback` | `{scan_id, is_correct, correct_label?, comment?}` |
| GET | `/api/v1/model/latest` | Current model version + download URL + checksum |
| GET | `/health` | Health check |

- Validate image type/size (max ~10 MB), strip EXIF GPS, rate-limit, CORS config, structured logging.
- Store uploaded images **only with user consent**; random filenames; retention policy.
- Pydantic schemas, OpenAPI docs at `/docs`, pytest tests for every endpoint.

**Predict response example**
```json
{
  "scan_id": "uuid",
  "unsure": false,
  "predictions": [
    {"label": "Tomato___Late_blight", "confidence": 0.91},
    {"label": "Tomato___Early_blight", "confidence": 0.05},
    {"label": "Tomato___healthy", "confidence": 0.01}
  ],
  "model_version": "v1.0.0"
}
```

### Database tables (server)
`scans(id, created_at, image_path?, top_label, confidence, model_version, crop_hint, consent)`, `feedback(id, scan_id, is_correct, correct_label, comment, created_at)`, `diseases(id, crop, data_json, version)`, `model_versions(version, url, sha256, metrics_json, released_at)`.

---

## 9. Project Folder Structure

```
cropdoc/
├── README.md
├── docs/                    # this spec, model cards, dataset notes
├── data/
│   ├── DATASETS.md          # sources + licences
│   ├── raw/  processed/  splits/
│   └── labels.json
├── ml/
│   ├── notebooks/           # EDA, experiments
│   ├── src/
│   │   ├── dataset.py  augment.py  models.py
│   │   ├── train.py  evaluate.py  calibrate.py
│   │   ├── gradcam.py  export_tflite.py
│   ├── configs/             # YAML per experiment
│   └── requirements.txt
├── models/                  # exported .tflite/.onnx + labels + model_card.md
├── kb/
│   ├── diseases/*.yaml
│   └── translations/{en,hi,kn}.json
├── backend/
│   ├── app/ (main.py, routers/, schemas/, services/, db/)
│   ├── tests/
│   ├── Dockerfile
│   └── requirements.txt
├── mobile/                  # Flutter app
│   ├── lib/ (screens/, widgets/, services/, models/, l10n/)
│   ├── assets/ (model.tflite, labels.json, kb.db)
│   └── test/
├── docker-compose.yml
└── .github/workflows/ci.yml
```

---

## 10. Privacy, Safety & Ethics
- Ask consent before uploading/saving images; allow full offline use with **zero** upload.
- Remove location metadata; no tracking/ads; allow "delete my data".
- Clear disclaimer: *"This is an AI-assisted suggestion, not a guaranteed diagnosis. For serious cases consult a local agriculture expert."*
- Do not recommend banned pesticides; always show safety gear + label-follow warning.
- Document dataset licences and model limitations in `model_card.md`.
- Test for bias: crops/regions with little data will perform worse — state this openly in the app ("Supported crops" list).

---

## 11. Testing Plan
- **ML:** unit tests for dataset loading/label map; fixed regression test set; per-class metric report on every new model.
- **Backend:** pytest for all endpoints, invalid/corrupt images, oversized files.
- **App:** widget tests, integration test of scan→result flow, offline test (airplane mode), low-end device performance test, language switch test.
- **Field test:** give the app to 5–10 real farmers/gardeners; record confusion, wrong results, UX problems; fix and retest.

---

## 12. Success Metrics
- Field-test macro-F1 (primary ML metric) and top-3 accuracy
- Calibration error (ECE) and correct "unsure" rate on non-plant images
- Inference time on mid-range phone (< 300 ms) and app size
- User-reported "advice was helpful" rate
- Task completion: new user gets a result in under 30 seconds

---

## 13. Risks & Mitigations

| Risk | Mitigation |
|---|---|
| Model fails on real farm photos | Mix field datasets, heavy augmentation, collect own data, report field metrics honestly |
| Wrong diagnosis → wrong spray | Confidence + unsure threshold, look-alike warnings, expert-help button, organic-first advice |
| Hallucinated prescriptions | Curated verified KB only; LLM never invents treatments |
| Duplicate/leaky data inflates accuracy | Deduplicate, split by source, frozen test set |
| Too few images for some diseases | Augmentation, class weights, few-shot/CLIP-style methods, targeted data collection |
| Model too big/slow for phones | MobileNetV3/EfficientNet-B0, quantisation, distillation |

---

## 14. Build Phases (OpenCode: follow in order)

**Phase 0 — Setup (day 1):** create repo + folder structure, README, Python venv, Flutter project, CI skeleton.

**Phase 1 — Data (week 1):** download datasets, write `DATASETS.md`, build `labels.json`, dedupe, create splits, add "unknown/non-plant" class, EDA notebook with class counts and sample grids.

**Phase 2 — Baseline model (week 1–2):** train MobileNetV3 with the 3-stage recipe, log to W&B/MLflow, evaluate on lab and field test sets, produce confusion matrix and `model_card.md` v0.

**Phase 3 — Improve model (week 2–3):** domain-adaptation fine-tune on field data, try EfficientNet/ConvNeXt, temperature scaling, OOD threshold, Grad-CAM; pick the best accuracy/size trade-off; export to TFLite (int8/fp16) and verify accuracy after export.

**Phase 4 — Knowledge base (parallel with 3):** write YAML entries for all supported classes from verified sources, add Hindi/Kannada translations, validation script (schema + required sources).

**Phase 5 — Backend (week 3):** FastAPI endpoints, DB, model loading, feedback, Docker, tests.

**Phase 6 — Mobile app (week 3–5):** screens from Section 7, camera + quality checks, TFLite inference, KB lookup, history (SQLite), localisation, offline mode, TTS.

**Phase 7 — Integration & polish (week 5–6):** optional server re-check, model update check, PDF export, Grad-CAM view, accessibility, performance tuning.

**Phase 8 — Field testing & release (week 6+):** test with real users, fix issues, release APK, publish model card + docs.

**Definition of done per phase:** code runs, tests pass, README updated, results/metrics saved in `docs/`.

---

## 15. Instructions Summary for OpenCode

1. Read this whole file first; propose a short plan before coding.
2. Use the stack in Section 3 unless told otherwise.
3. Never skip the held-out field test set; never report lab-only accuracy as the final result.
4. Never invent treatments or doses — use only the verified KB; mark unknowns `TODO: expert review`.
5. Keep everything reproducible: pinned requirements, seeds, configs, versioned models.
6. Commit small, with clear messages; update docs as you go.
7. At the end of each phase, summarise what was built, the metrics, and what is next.
