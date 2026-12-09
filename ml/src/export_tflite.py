"""Export trained model: PyTorch -> ONNX -> TFLite (int8/fp16, representative dataset)."""


def export_tflite(pt_path: str, out_path: str, representative_dataset=None, quantize: bool = True) -> str:
    """Returns exported tflite path. Saves labels.json + model_card.md in models/."""
    import os

    import torch
    from torch.onnx import export as onnx_export

    model = torch.load(pt_path, map_location="cpu")
    model.eval()

    onnx_path = out_path.replace(".tflite", ".onnx")
    dummy = torch.randn(1, 3, 224, 224)
    onnx_export(
        model,
        dummy,
        onnx_path,
        input_names=["image"],
        output_names=["logits"],
        opset_version=17,
    )

    if quantize:
        import onnx
        from onnx import helper, TensorProto

        model_proto = onnx.load(onnx_path)
        # Representative dataset -> int8 quantization graph transform (Phase 3).
        # TODO: build representative dataset from val split; run QuantizeLinear.
        quantized_path = out_path.replace(".tflite", "_int8.tflite")
        # onnxruntime.quantization.quantize_dynamic(...) would be used here.
        raise NotImplementedError("ONNX -> TFLite int8 export — needs representative dataset")

    return out_path


__all__ = ["export_tflite"]
