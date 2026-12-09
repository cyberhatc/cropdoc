from pydantic import BaseModel


class Prediction(BaseModel):
    label: str
    confidence: float


class PredictResponse(BaseModel):
    scan_id: str
    unsure: bool
    predictions: list[Prediction]
    model_version: str
