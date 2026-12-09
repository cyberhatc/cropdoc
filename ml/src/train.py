"""Training entrypoint: stage-1 warm-up -> stage-2 fine-tune -> stage-3 domain adapt."""

import argparse
import random
import time
from pathlib import Path

import numpy as np
import torch
import torch.nn as nn
from torch.optim import AdamW
from torch.optim.lr_scheduler import CosineAnnealingLR
from torch.utils.data import DataLoader

from ml.src import augment, models

CHECKPOINT_DIR = Path("checkpoints")

STAGES = {
    "stage1": {"epochs": 3, "lr": 1e-3, "freeze_backbone": True},
    "stage2": {"epochs": 20, "lr": 1e-4, "freeze_backbone": False},
    "stage3": {"epochs": 20, "lr": 1e-5, "freeze_backbone": False},
}


def set_seed(seed: int = 42) -> None:
    random.seed(seed)
    np.random.seed(seed)
    torch.manual_seed(seed)
    torch.cuda.manual_seed_all(seed)


def build_loader(
    train_dir: str,
    val_dir: str,
    batch_size: int = 32,
    num_workers: int = 2,
    train_transform=None,
) -> tuple[DataLoader, DataLoader]:
    from torchvision import datasets, transforms

    train_tf = train_transform or augment.get_train_transforms()
    train_ds = datasets.ImageFolder(train_dir, transform=train_tf)
    val_tf = augment.get_eval_transforms()
    val_ds = datasets.ImageFolder(val_dir, transform=val_tf)

    train_loader = DataLoader(train_ds, batch_size=batch_size, shuffle=True, num_workers=num_workers)
    val_loader = DataLoader(val_ds, batch_size=batch_size, shuffle=False, num_workers=num_workers)
    return train_loader, val_loader


def freeze_backbone(model: nn.Module) -> None:
    children = list(model.children())
    for param in model.parameters():
        param.requires_grad = False
    if children and isinstance(children[-1], nn.Linear):
        for param in children[-1].parameters():
            param.requires_grad = True


def unfreeze(model: nn.Module) -> None:
    for param in model.parameters():
        param.requires_grad = True


def run_stage(
    model: nn.Module,
    loader: DataLoader,
    optimizer: torch.optim.Optimizer,
    scheduler,
    loss_fn: nn.Module,
    epochs: int,
) -> float:
    model.train()
    total_loss = 0.0
    for epoch in range(epochs):
        start = time.time()
        for x, y in loader:
            optimizer.zero_grad()
            preds = model(x)
            loss = loss_fn(preds, y)
            loss.backward()
            optimizer.step()
        scheduler.step()
        total_loss += loss.item() * x.size(0)
        print(f"epoch {epoch} loss {loss.item():.4f} ({time.time()-start:.1f}s)")
    return total_loss / len(loader.dataset)


def main(args: argparse.Namespace) -> None:
    set_seed(args.seed)
    print(f"stage={args.stage} model={args.model} epochs={args.epochs}")

    train_loader, val_loader = build_loader(
        train_dir=args.train_dir,
        val_dir=args.val_dir,
        batch_size=args.batch_size,
    )
    num_classes = len(train_loader.dataset.classes)
    model = models.build_model(model_name=args.model, num_classes=num_classes)
    criterion = nn.CrossEntropyLoss()

    order = ["stage1", "stage2", "stage3"] if args.stage == "all" else [args.stage]
    checkpoint_dir = Path(args.checkpoint_dir)
    checkpoint_dir.mkdir(parents=True, exist_ok=True)

    for stage in order:
        cfg = STAGES[stage]
        if cfg["freeze_backbone"]:
            freeze_backbone(model)
        else:
            unfreeze(model)
        optimizer = AdamW(model.parameters(), lr=cfg["lr"], weight_decay=1e-2)
        scheduler = CosineAnnealingLR(optimizer, T_max=max(1, cfg["epochs"]))
        start = time.time()
        loss = run_stage(model, train_loader, optimizer, scheduler, criterion, cfg["epochs"])
        print(f"{stage} done loss={loss:.4f} ({time.time()-start:.1f}s)")
        torch.save({"model": model.state_dict(), "stage": stage}, checkpoint_dir / f"{args.model}_{stage}.pt")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--stage", default="all")
    parser.add_argument("--model", default="mobilenetv3_large")
    parser.add_argument("--epochs", type=int, default=60)
    parser.add_argument("--train-dir", default="data/splits/train")
    parser.add_argument("--val-dir", default="data/splits/val")
    parser.add_argument("--batch-size", type=int, default=32)
    parser.add_argument("--num-classes", type=int, default=1)
    parser.add_argument("--seed", type=int, default=42)
    parser.add_argument("--checkpoint-dir", default="checkpoints")
    args = parser.parse_args()
    main(args)
