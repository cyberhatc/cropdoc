"""Calibration: temperature scaling for softmax confidence calibration (ECE-aware)."""

import numpy as np


def temperature_scaling(logits: np.ndarray, targets: np.ndarray, val_loader) -> float:
    """Fit temperature T via validation set (grid + refinement)."""
    raise NotImplementedError("Implement temperature scaling — Phase 2/3")


def expected_calibration_error(
    probs: np.ndarray, targets: np.ndarray, n_bins: int = 10
) -> float:
    """ECE: mean |accuracy - confidence| across bins."""
    confidences = probs.max(axis=1)
    predictions = probs.argmax(axis=1)
    correct = (predictions == targets).mean()
    ece = 0.0
    bins = np.linspace(0.0, 1.0, n_bins + 1)
    for i in range(n_bins):
        mask = (confidences >= bins[i]) & (confidences < bins[i + 1])
        if not np.any(mask):
            continue
        acc = np.mean(predictions[mask] == targets[mask])
        conf = np.mean(confidences[mask])
        ece += (mask.sum() / len(probs)) * abs(acc - conf)
    return float(ece)


__all__ = ["temperature_scaling", "expected_calibration_error"]
