"""Strip Keras preprocessing (Rescaling+Normalization+Rescaling) from the
CropGuard EfficientNet-B0 model and replace with ONE Rescaling layer, so the
TFLite export needs only builtin ops (no SELECT_TF_OPS / Flex delegate)."""
import os
os.environ.setdefault("TF_CPP_MIN_LOG_LEVEL", "3")
import numpy as np
import tensorflow as tf
from PIL import Image

import os
import sys

SRC = os.environ.get("MODEL_SRC", "/tmp/opencode/cropguard/b0_final.keras")
OUT = os.environ.get("MODEL_OUT", "/tmp/opencode/cropguard/b0_pure.tflite")
m = tf.keras.models.load_model(SRC)

# --- exact preprocessing math from layers 1..3 ---
s1 = float(m.layers[1].scale)                      # 1/255
mean = m.layers[2].mean.numpy().ravel().astype("float64")   # [0.485 0.456 0.406]
var = m.layers[2].variance.numpy().ravel().astype("float64")  # [0.229 0.224 0.225]
s3 = np.asarray(m.layers[3].scale, dtype="float64")          # 1/sqrt(var)
# Empirically (verified vs sub-model): y = s3 * (x/255 - mean) / sqrt(var),
# and s3 == 1/sqrt(var), so total = s3^2 * (x/255 - mean) approximately.
inv_std = 1.0 / np.sqrt(var)
total = inv_std * s3
scale = total / 255.0
offset = -mean * total
print("combined scale:", scale)
print("combined offset:", offset)

# --- rebuild graph: Input -> Rescaling -> original layers[4:] ---
new_in = tf.keras.Input(shape=(224, 224, 3), name="input")
x = tf.keras.layers.Rescaling(scale=scale.tolist(), offset=offset.tolist(), name="preproc")(new_in)

tensor_map = {id(m.input): x, id(m.layers[3].output): x}
for layer in m.layers[4:]:
    node = layer._inbound_nodes[0]
    in_tensors = node.input_tensors
    args = []
    for t in in_tensors:
        if id(t) not in tensor_map:
            # BatchNorm moving stats etc. are not graph tensors; unresolved
            # inputs usually come from skipped preprocessing outputs.
            raise KeyError(f"unmapped tensor for layer {layer.name}: {t}")
        args.append(tensor_map[id(t)])
    if len(args) == 1:
        out = layer(args[0])
    else:
        out = layer(args)
    # layer.output may be a single tensor or list/tuple
    outs = out if isinstance(out, (list, tuple)) else [out]
    orig_outs = layer.output if isinstance(layer.output, (list, tuple)) else [layer.output]
    for o_new, o_old in zip(outs, orig_outs):
        tensor_map[id(o_old)] = o_new

new_model = tf.keras.Model(new_in, tensor_map[id(m.output)], name="b0_pure")
print("rebuilt model layers:", len(new_model.layers))

# --- equivalence check on random + real images ---
rng = np.random.default_rng(1)
tests = {"random": rng.uniform(0, 255, size=(1, 224, 224, 3)).astype("float32")}
for name, path in [
    ("tomato_lb", "/tmp/opencode/e2e/tomato_late_blight.jpg"),
    ("tomato_lb2", "/tmp/opencode/e2e/tomato_late_blight2.jpg"),
    ("corn_rust", "/tmp/opencode/e2e2/corn_rust.jpg"),
    ("apple_scab", "/tmp/opencode/e2e2/apple_scab.jpg"),
    ("grape_black_rot", "/tmp/opencode/e2e2/grape_black_rot.jpg"),
    ("squash_powdery", "/tmp/opencode/e2e2/squash_powdery.jpg"),
    ("potato_blight", "/tmp/opencode/e2e2/potato_early_blight.jpg"),
]:
    im = Image.open(path).convert("RGB").resize((224, 224))
    tests[name] = np.asarray(im, dtype="float32")[None, ...]

labels = open("/home/mike/Desktop/mikedevil/alldown/opensource/CropDoc/mobile/assets/Labels.txt").read().splitlines()
expected = {
    "tomato_lb": "Tomato___Late_blight", "tomato_lb2": "Tomato___Late_blight",
    "corn_rust": "Corn_(maize)___Common_rust_", "apple_scab": "Apple___Apple_scab",
    "grape_black_rot": "Grape___Black_rot", "squash_powdery": "Squash___Powdery_mildew",
    "potato_blight": "Potato___Early_blight",
}
for name, x in tests.items():
    a = m(x, training=False).numpy()[0]
    b = new_model(x, training=False).numpy()[0]
    top = labels[int(np.argmax(b))]
    print(f"{name}: maxdiff={np.abs(a-b).max():.2e} top={top} conf={b.max():.3f} expected={expected.get(name,'-')}")

# --- convert to pure-builtin TFLite ---
# Force float32 compute: original layers are mixed_float16, and f16 tf.* ops
# (Conv2D/Sigmoid/...) refuse to lower to builtin tfl.* ops.
for layer in new_model.layers:
    try:
        layer.dtype_policy = tf.keras.mixed_precision.Policy("float32")
    except Exception:
        pass
converter = tf.lite.TFLiteConverter.from_keras_model(new_model)
converter.target_spec.supported_ops = [tf.lite.OpsSet.TFLITE_BUILTINS]
converter.optimizations = [tf.lite.Optimize.DEFAULT]
converter.target_spec.supported_types = [tf.float16]
converter.inference_output_type = tf.float32
tflite = converter.convert()
open(OUT, "wb").write(tflite)
print("tflite bytes:", len(tflite))

# --- verify with interpreter + check for Flex/custom ops ---
interp = tf.lite.Interpreter(model_content=tflite)
interp.allocate_tensors()
ops = set()
for d in interp._get_ops_details():
    ops.add(d["op_name"])
print("ops sample:", sorted(ops)[:20])
print("flex/custom present:", [o for o in ops if "Flex" in o or "CUSTOM" in o.upper()])
inp = interp.get_input_details()[0]
print("input:", inp["shape"], inp["dtype"])
for name, x in tests.items():
    if name == "random":
        continue
    interp.set_tensor(inp["index"], x)
    interp.invoke()
    out = interp.get_tensor(interp.get_output_details()[0]["index"])[0]
    order = np.argsort(out)[::-1][:3]
    print(f"TFLITE {name}: " + ", ".join(f"{labels[i]}={out[i]:.3f}" for i in order) + f" | expected {expected.get(name)}")
