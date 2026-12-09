from fastapi.testclient import TestClient
from PIL import Image

from app.main import app

client = TestClient(app)


def test_health() -> None:
    response = client.get("/health")
    assert response.status_code == 200
    assert response.json() == {"status": "ok"}


def test_predict_requires_image() -> None:
    response = client.post("/api/v1/predict")
    assert response.status_code == 422


def test_predict_rejects_oversized_image() -> None:
    big = b"x" * (10 * 1024 * 1024 + 1)
    response = client.post(
        "/api/v1/predict",
        files={"image": ("big.jpg", big, "image/jpeg")},
    )
    assert response.status_code == 413


def test_diseases_list() -> None:
    response = client.get("/api/v1/diseases")
    assert response.status_code == 200
    assert "items" in response.json()


def test_disease_not_found() -> None:
    response = client.get("/api/v1/diseases/DoesNotExist___Nope")
    assert response.status_code == 404


def test_model_latest() -> None:
    response = client.get("/api/v1/model/latest")
    assert response.status_code == 200
    assert "version" in response.json()


def test_feedback() -> None:
    response = client.post(
        "/api/v1/feedback",
        json={
            "scan_id": "test-scan",
            "is_correct": True,
            "correct_label": "Tomato___Late_blight",
            "comment": "felt right",
        },
    )
    assert response.status_code == 200
    assert response.json()["status"] == "received"
