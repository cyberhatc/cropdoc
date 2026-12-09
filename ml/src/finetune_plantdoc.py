"""Domain-adapt the CropGuard EfficientNet-B0 (PlantVillage lab) on REAL
PlantDoc field photos (CC-BY-4.0), evaluated honestly on a frozen test split.

Modes:
  --mode eval     evaluate a .keras model on val/test crops (top-1 exact +
                  crop accuracy), no training.
  --mode finetune unfreze top blocks + head, train on train split only,
                  select checkpoint on val, report frozen-test result.

Preprocessing: images are fed RAW [0,255] float32 resized 224x224 bilinear —
the preprocessing layers inside the Keras model handle scaling (see
ml/src/convert_cropguard.py for the fused equivalent).

Reproduce:
  PYTHONPATH=~/tflibs python ml/src/finetune_plantdoc.py --mode eval \
      --model /tmp/opencode/cropguard/b0_final.keras
"""
import argparse
import json
import os
from pathlib import Path

os.environ.setdefault("TF_CPP_MIN_LOG_LEVEL", "2")
import numpy as np
import tensorflow as tf

LABELS_PATH = Path(__file__).resolve().parents[2] / "mobile/assets/Labels.txt"
DATA_ROOT = Path.home() / "plantdoc_data/crops"
OUT_MODEL = Path.home() / "plantdoc_data/b0_field_best.keras"


def load_split(split: str, labels: list[str]):
    files, ys = [], []
    idx = {l: i for i, l in enumerate(labels)}
    for d in sorted((DATA_ROOT / split).iterdir()):
        if not d.is_dir():
            continue
        if d.name not in idx:
            continue
        for f in sorted(d.glob("*.jpg")):
            files.append(str(f))
            ys.append(idx[d.name])
    return files, np.array(ys)


def make_ds(files, ys, labels, batch=16, augment=False):
    n = len(labels)
    ds = tf.data.Dataset.from_tensor_slices((files, ys))

    def decode(path, y):
        img = tf.io.read_file(path)
        img = tf.io.decode_jpeg(img, channels=3)
        img = tf.image.resize(img, (224, 224), method="bilinear")
        img = tf.cast(img, tf.float32)
        return img, tf.one_hot(y, n)

    ds = ds.map(decode, num_parallel_calls=tf.data.AUTOTUNE)
    if augment:
        aug = tf.keras.Sequential(
            [
                tf.keras.layers.RandomFlip("horizontal_and_vertical"),
                tf.keras.layers.RandomRotation(0.12),
                tf.keras.layers.RandomZoom(0.15),
                tf.keras.layers.RandomBrightness(0.2),
                tf.keras.layers.RandomContrast(0.2),
            ]
        )
        ds = ds.map(lambda x, y: (aug(x, training=True), y), num_parallel_calls=tf.data.AUTOTUNE)
    return ds.shuffle(1024, seed=42) if augment else ds, ds.batch(batch).prefetch(tf.data.AUTOTUNE)


def evaluate(model, split, labels, batch=32):
    files, ys = load_split(split, labels)
    ds = tf.data.Dataset.from_tensor_slices((files, ys))
    n = len(labels)

    def decode(path, y):
        img = tf.io.read_file(path)
        img = tf.io.decode_jpeg(img, channels=3)
        img = tf.image.resize(img, (224, 224), method="bilinear")
        return tf.cast(img, tf.float32), y

    ds = ds.map(decode, num_parallel_calls=tf.data.AUTOTUNE).batch(batch)
    probs = model.predict(ds, verbose=0)
    pred = probs.argmax(axis=1)
    top1 = float((pred == ys).mean())
    crop_of = [l.split("___")[0] for l in labels]
    crop_acc = float(np.mean([crop_of[p] == crop_of[t] for p, t in zip(pred, ys)]))
    return {"split": split, "n": len(ys), "top1": top1, "crop_acc": crop_acc}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--mode", choices=["eval", "finetune"], required=True)
    ap.add_argument("--model", default="/tmp/opencode/cropguard/b0_final.keras")
    ap.add_argument("--epochs", type=int, default=3)
    ap.add_argument("--batch", type=int, default=16)
    ap.add_argument("--lr", type=float, default=1e-5)
    ap.add_argument("--unfreeze-last", type=int, default=60)
    args = ap.parse_args()

    labels = LABELS_PATH.read_text().splitlines()
    assert len(labels) == 38, len(labels)
    model = tf.keras.models.load_model(args.model)

    if args.mode == "eval":
        for split in ("val", "test"):
            print(json.dumps(evaluate(model, split, labels)))
        return

    # --- fine-tune: unfreeze top layers (BN stays frozen) ---
    for layer in model.layers:
        layer.trainable = False
    trainable = 0
    for layer in model.layers[-args.unfreeze_last:]:
        if isinstance(layer, tf.keras.layers.BatchNormalization):
            continue
        layer.trainable = True
        trainable += 1
    print(f"trainable layers (of last {args.unfreeze_last}): {trainable}")

    files, ys = load_split("train", labels)
    # class weights (balanced)
    counts = np.bincount(ys, minlength=len(labels))
    cw = {i: float(len(ys) / (len(labels) * max(c, 1))) for i, c in enumerate(counts)}
    sample_weights = np.array([cw[y] for y in ys], dtype="float32")

    tr_files, tr_ys = files, ys
    ds_tr = tf.data.Dataset.from_tensor_slices((tr_files, tr_ys, sample_weights))

    def decode_tr(path, y, w):
        img = tf.io.read_file(path)
        img = tf.io.decode_jpeg(img, channels=3)
        img = tf.image.resize(img, (224, 224), method="bilinear")
        return tf.cast(img, tf.float32), tf.one_hot(y, len(labels)), w

    aug = tf.keras.Sequential(
        [
            tf.keras.layers.RandomFlip("horizontal_and_vertical"),
            tf.keras.layers.RandomRotation(0.12),
            tf.keras.layers.RandomZoom(0.15),
            tf.keras.layers.RandomBrightness(0.2),
            tf.keras.layers.RandomContrast(0.2),
        ]
    )
    ds_tr = (
        ds_tr.map(decode_tr, num_parallel_calls=tf.data.AUTOTUNE)
        .map(lambda x, y, w: (aug(x, training=True), y, w), num_parallel_calls=tf.data.AUTOTUNE)
        .shuffle(1024, seed=42)
        .batch(args.batch)
        .prefetch(tf.data.AUTOTUNE)
    )

    # val dataset (categorical, no weights) for checkpoint selection
    vfiles, vys = load_split("val", labels)
    ds_val_raw = tf.data.Dataset.from_tensor_slices((vfiles, vys))

    def decode_v(path, y):
        img = tf.io.read_file(path)
        img = tf.io.decode_jpeg(img, channels=3)
        img = tf.image.resize(img, (224, 224), method="bilinear")
        return tf.cast(img, tf.float32), tf.one_hot(y, len(labels))

    ds_val = ds_val_raw.map(decode_v, num_parallel_calls=tf.data.AUTOTUNE).batch(args.batch)

    opt = tf.keras.optimizers.Adam(learning_rate=tf.keras.optimizers.schedules.CosineDecay(
        args.lr, decay_steps=max(1, args.epochs * (len(tr_files) // args.batch))))
    model.compile(
        optimizer=opt,
        loss=tf.keras.losses.CategoricalCrossentropy(label_smoothing=0.05),
        metrics=[tf.keras.metrics.TopKCategoricalAccuracy(k=1, name="top1")],
    )
    ckpt = tf.keras.callbacks.ModelCheckpoint(
        str(OUT_MODEL), monitor="val_top1", mode="max", save_best_only=True, verbose=1
    )
    model.fit(ds_tr, epochs=args.epochs, validation_data=ds_val, callbacks=[ckpt], verbose=2)

    best = tf.keras.models.load_model(str(OUT_MODEL))
    print("FINAL_EPOCH_MODEL(test):", json.dumps(evaluate(model, "test", labels)))
    print("FINETUNED(test):", json.dumps(evaluate(best, "test", labels)))
    print("FINETUNED(val):", json.dumps(evaluate(best, "val", labels)))
    print("saved best ->", OUT_MODEL)


if __name__ == "__main__":
    main()
