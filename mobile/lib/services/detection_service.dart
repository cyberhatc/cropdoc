import "dart:typed_data";

import "package:flutter/foundation.dart";
import "package:flutter_tflite/flutter_tflite.dart";
import "package:http/http.dart" as http;

import "../models/scan_result.dart";

/// Detection service: on-device TFLite first (offline), server re-check when online.
/// Phase 6 wires tflite_flutter; Phase 7 adds server re-check.
class DetectionService {
  List<String> _labels = [];
  final String backendBaseUrl;

  DetectionService({this.backendBaseUrl = "http://10.0.2.2:8000"});

  Future<void> loadModel(String assetPath, List<String> labels) async {
    _labels = labels;
    // Phase 6: load tflite asset, run inference, softmax, confidence/OOD check.
  }

  Future<ScanResult> scan({
    required Uint8List imageBytes,
    String? cropHint,
  }) async {
    // Phase 6: run tflite model -> softmax -> confidence/OOD -> KB lookup.
    // Phase 7: if online & consented, POST to backend /api/v1/predict for re-check.

    // Build NCHW float tensor (1, 3, 224, 224) with ImageNet normalization.
    // final input = _imageToNCHW(imageBytes);
    final input = <double>[];
    // ignore: avoid_print
    print("TFLite inference pending real asset: $input");

    final outputs = await FlutterTflite.runTflite(input: [input]);
    final probs = outputs.isNotEmpty ? outputs[0][0] : <double>[];
    final maxIndex = 0;
    final confidence = probs.isNotEmpty ? (probs.first) : 0.0;
    final label = _labels.isNotEmpty ? _labels[maxIndex] : "Unknown";

    return ScanResult(
      scanId: "local-${DateTime.now().millisecondsSinceEpoch}",
      unsure: confidence < 0.4,
      predictions: [
        Prediction(label: label, confidence: confidence),
      ],
      modelVersion: "v0.1.0-local",
      timestamp: DateTime.now(),
    );
  }

  Future<ScanResult> scanFromGallery(Uint8List imageBytes) async {
    return scan(imageBytes: imageBytes);
  }

  /// Phase 7: online re-check via backend when consent given.
  /// Falls back to the on-device result when offline / server unreachable.
  Future<ScanResult?> serverRecheck(Uint8List imageBytes, {String? cropHint}) async {
    try {
      final request = http.MultipartRequest(
        "POST",
        Uri.parse("$backendBaseUrl/api/v1/predict"),
      )..files.add(
          http.MultipartFile.fromBytes(imageBytes,
              filename: "leaf.jpg",
              contentType: http.MediaType("image", "jpeg")));
      final streamed = await http.Client().send(request);
      final response = await http.Response.fromStream(streamed);
      if (response.statusCode != 200) return null;

      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final predictions = (body["predictions"] as List)
          .cast<Map<String, dynamic>>()
          .map((p) => Prediction(
                label: p["label"].toString(),
                confidence: (p["confidence"] as num).toDouble(),
              ))
          .toList();
      return ScanResult(
        scanId: body["scan_id"]?.toString() ?? "unknown",
        unsure: body["unsure"] == true,
        predictions: predictions,
        modelVersion: body["model_version"]?.toString() ?? "unknown",
        timestamp: DateTime.now(),
      );
    } on Exception {
      return null; // offline -> keep the on-device result
    }
  }
}
