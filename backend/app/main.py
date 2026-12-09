"""CropDoc FastAPI backend."""

from fastapi import FastAPI

from app.db.database import init_db
from app.routers import diseases, feedback, model, predict

init_db()

app = FastAPI(
    title="CropDoc API",
    description="Crop disease detection backend — predictions + knowledge base lookup.",
    version="0.1.0",
)

app.include_router(predict.router)
app.include_router(diseases.router)
app.include_router(model.router)
app.include_router(feedback.router)


@app.get("/health")
def health():
    return {"status": "ok"}
