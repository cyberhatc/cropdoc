"""Model builders for CropDoc training (timm backbones -> classifier heads)."""

import torch
import torch.nn as nn
import torchvision.models as tv


def build_model(model_name: str = "mobilenetv3_large", num_classes: int = 1) -> nn.Module:
    """Build a pretrained classifier. num_classes=1 => binary (healthy vs disease) placeholder."""
    backbone = tv.models.mobilenet_v3_large(weights="IMAGENET1K_V1")
    backbone.classifier = nn.Identity()
    model = nn.Sequential(
        backbone,
        nn.Dropout(0.2),
        nn.Linear(backbone.classifier[1].in_features, num_classes),
    )
    return model


def build_backbone_for_transfer(model_name: str = "efficientnet_b0") -> nn.Module:
    factory = getattr(__import__("timm", fromlist=["models"]), "create_model")
    return factory(model_name, pretrained=True)


__all__ = ["build_model", "build_backbone_for_transfer"]
