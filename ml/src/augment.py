"""Data augmentation for training (real-world oriented)."""

import albumentations as A
from albumentations.pytorch import ToTensorV2
import numpy as np


def get_train_transforms() -> A.Compose:
    return A.Compose(
        [
            A.RandomResizedCrop(
                size=(224, 224),
                scale=(0.8, 1.0),
                ratio=(0.9, 1.1),
                p=0.9,
            ),
            A.HorizontalFlip(p=1.0),
            A.Rotate(limit=30, p=0.9),
            A.ColorJitter(
                brightness=0.3, contrast=0.3, hue=0.1, saturation=0.3, p=0.7
            ),
            A.GaussianBlur(blur_limit=(3, 7), p=0.3),
            A.GaussNoise(var_limit=(10, 50), p=0.3),
            A.ToFloat32(max_value=255.0),
            ToTensorV2(),
        ],
        bbox_params=None,
    )


def get_eval_transforms() -> A.Compose:
    return A.Compose(
        [
            A.Resize(224, 224, p=1.0),
            A.ToFloat32(max_value=255.0),
            ToTensorV2(),
        ],
    )


__all__ = ["get_train_transforms", "get_eval_transforms"]
