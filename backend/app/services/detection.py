"""Detection service: model inference + KB lookup + unsure handling."""

import uuid

from app.schemas.predict import PredictResponse, Prediction

MODEL_VERSION = "v0.1.0-stub"


def predict(image_bytes: bytes, crop_hint: str | None = None) -> PredictResponse:
    """Stub inference until Phase 2 model is trained + exported to TFLite.

    Phase 2 will replace this with TFLite/ONNX Runtime inference.
    Phase 8: real model version from /api/v1/model/latest when online.
    """
    return PredictResponse(
        scan_id=str(uuid.uuid4()),
        unsure=True,  # stub: never guess in Phase 0/1
        predictions=[
            Prediction(label="Unknown", confidence=0.42),
        ],
        model_version=MODEL_VERSION,
    )


__all__ = ["predict", "MODEL_VERSION"]
