# CropDoc — Phase Status (PM view)

## Phase Gates

| Phase | Scope | Status | Gate |
|---|---|---|---|
| 0 | Setup | ✅ **PASSED** | repo+scaffold+CI ✅ |
| 1 | Data | 🟡 Partial | ⬜ Download + splits |
| 2 | Baseline | 🟡 Train loop done; run pending | ⬜ Trained model |
| 3 | Improve | 🟡 Grad-CAM/TFLite v1 | ⬜ Exported weights |
| 4 | KB | 🟡 8 entries + i18n | ⬜ Expert-reviewed |
| 5 | Backend | 🟡 Endpoints+DB scaffold | ⬜ Tests green |
| 6 | Mobile | 🟡 Screens+services scaffold | ⬜ TFLite/TTS/sqflite |
| 7 | Integration | 🟡 Server re-check wired | ⬜ PDF/Grad-CAM/perf |
| 8 | Field testing | 🟡 Plan written | ⬜ Real users |

## Blockers

1. PyPI network access blocked → backend/ML deps cannot install here.
2. Flutter SDK first-run timed out → mobile deps cannot resolve here.
3. Dataset download blocked → Phase 1/2 runtime work impossible.

## Decisions made (as project manager)

- Repo root = `/home/mike/Desktop/mikedevil/alldown/opensource/CropDoc`
- Backend port 8000, DB SQLite dev / PostgreSQL prod (docker-compose).
- Mobile backend host `10.0.2.2:8000` (Android emulator loopback).
- No LLM-generated treatment content — KB-only (spec §2.3).

## Next sprint (Phase 7 finish → Phase 8)

1. Wire PDF export + Grad-CAM view into result screen (Phase 7).
2. Complete TFLite/TTS/sqflite service implementations (Phase 6).
3. Run backend tests once deps installable.
4. Field testing with real farmers (Phase 8).
