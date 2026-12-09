# Field Testing Plan — CropDoc

Phase 8: real-user validation before release.

## Protocol

- Recruit 5–10 real farmers / gardeners (target regions/crops per MVP scope).
- Procedure per user: onboarding → scan → result → advice → follow-up.
- Record: confusion, wrong results, UX problems, task success time (< 30 s goal).

## Metrics to collect

- Field macro-F1 / top-3 accuracy (primary ML metric).
- Calibration error (ECE) and correct "unsure" rate on non-plant images.
- Inference time on mid-range phone (< 300 ms target).
- User-reported "advice was helpful" rate.

## Success criteria before release

- Field macro-F1 ≥ baseline target with honest reporting.
- Unsure handling works on non-plant / low-confidence images.
- Task completion < 30 s for new users.
- Advisory content sourced from reviewed KB only.

## Open questions

- Kisan Call Centre number validity (1800-180-1551) — verify before shipping.
- Local agriculture officer network for escalation.
