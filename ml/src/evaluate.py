"""Evaluation: top-1/top-3 accuracy, macro-F1, per-class metrics, confusion matrix."""

import numpy as np


def topk_accuracy(preds: np.ndarray, labels: np.ndarray, k: int = 1) -> float:
    matches = 0
    for p, y in zip(preds, labels):
        if y in p[:k]:
            matches += 1
    return matches / len(labels)


def macro_f1(preds: np.ndarray, labels: np.ndarray, n_classes: int) -> float:
    f1s = []
    for c in range(n_classes):
        tp = np.sum((np.argmax(preds, axis=1) == c) & (labels == c))
        fp = np.sum((np.argmax(preds, axis=1) == c) & (labels != c))
        fn = np.sum((np.argmax(preds, axis=1) != c) & (labels == c))
        precision = tp / (tp + fp) if (tp + fp) > 0 else 0.0
        recall = tp / (tp + fn) if (tp + fn) > 0 else 0.0
        f1s.append(2 * precision * recall / (precision + recall) if (precision + recall) > 0 else 0.0)
    return float(np.mean(f1s))


__all__ = ["topk_accuracy", "macro_f1"]
