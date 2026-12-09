"""Grad-CAM: gradient-weighted class activation maps for explainability."""

import numpy as np
import torch


def _forward_hook(module, inputs, output):
    activations["value"] = output.detach()
    return output


def _backward_hook(module, grad_input, grad_output):
    gradients["value"] = grad_output[0].detach()
    return grad_input


activations: dict = {}
gradients: dict = {}


def gradcam(model, image: torch.Tensor, target_class_idx: int) -> np.ndarray:
    """Return Grad-CAM heatmap (H x W), normalized to [0, 1].

    Server-side first (this module), on-device later.
    """
    global activations, gradients
    activations = {}
    gradients = {}

    layer = None
    for name, module in model.named_modules():
        if isinstance(module, (torch.nn.Conv2d, torch.nn.BatchNorm2d)):
            layer = module

    if layer is None:
        raise ValueError("No conv layer found for Grad-CAM")

    handles = [
        layer.register_forward_hook(_forward_hook),
        layer.register_full_backward_hook(_backward_hook),
    ]
    try:
        model.eval()
        x = image.clone().requires_grad_(True)
        outputs = model(x)
        score = outputs[0, target_class_idx]
        score.backward()
    finally:
        for h in handles:
            h.remove()

    act = activations["value"][0]  # (C, H, W)
    grad = gradients["value"][0]  # (C, H, W)
    weights = (grad * act).sum(dim=0, keepdim=True).clamp_min(0).relu()
    cam = (weights * act).sum(dim=0)
    cam = cam - cam.min()
    max_val = cam.max()
    if max_val > 0:
        cam = cam / max_val
    return cam.cpu().numpy()


__all__ = ["gradcam"]
