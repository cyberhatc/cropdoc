import "dart:convert";
import "dart:math" as math;

import "package:flutter/foundation.dart";
import "package:flutter/services.dart" show rootBundle;
import "package:http/http.dart" as http;
import "package:image/image.dart" as img;
import "package:tflite_flutter/tflite_flutter.dart" as tfl;

import "../models/scan_result.dart";

/// Detection service: on-device TFLite first (offline), server re-check when online.
///
/// Bundled model: assets/model.tflite — EfficientNet-B0, 38 PlantVillage classes,
/// [1,224,224,3] float32 input, output [1,38] (order in assets/Labels.txt).
/// IMPORTANT: feed RAW pixels in [0,255] — this model's Keras Rescaling +
/// Normalization layers are baked in; external scaling destroys accuracy
/// (upstream README "Key Fix"). Source/licence: models/model_card.md.
/// If the model fails to load, [scan] falls back to a clearly-labelled
/// "unsure" stub (never guesses).
class DetectionService {
  static const String modelAsset = "assets/model.tflite";
  static const String labelsAsset = "assets/Labels.txt";
  static const String modelVersion = "v3-efficientnetb0-38class-field";

  /// Below this confidence the app says "I'm not sure" instead of guessing.
  static const double unsureThreshold = 0.40;

  final String backendBaseUrl;

  DetectionService({this.backendBaseUrl = "http://10.0.2.2:8000"});

  tfl.Interpreter? _interpreter;
  List<String> _labels = const [];
  Future<void>? _loading;

  Future<void> loadModel(String assetPath, List<String> labels) async {
    _labels = labels;
    await _ensureLoaded();
  }

  Future<void> _ensureLoaded() {
    return _loading ??= _load();
  }

  Future<void> _load() async {
    final labelsText = await rootBundle.loadString(labelsAsset);
    _labels = labelsText
        .split("\n")
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();
    _interpreter = await tfl.Interpreter.fromAsset(modelAsset);
  }

  /// Labels.txt already holds final ids ("Tomato___Late_blight"); older
  /// display-name labels ("Tomato Late Blight") are converted for safety.
  static String labelToId(String raw) {
    final trimmed = raw.trim();
    if (trimmed.contains("___")) return trimmed;
    String crop;
    String disease;
    if (trimmed.startsWith("Pepper Bell ")) {
      crop = "Pepper_Bell";
      disease = trimmed.substring("Pepper Bell ".length);
    } else {
      final firstSpace = trimmed.indexOf(" ");
      crop = firstSpace == -1 ? trimmed : trimmed.substring(0, firstSpace);
      disease = firstSpace == -1 ? "" : trimmed.substring(firstSpace + 1);
    }
    if (disease.toLowerCase() == "healthy") disease = "healthy";
    final diseaseId = disease.replaceAll(" ", "_");
    return diseaseId.isEmpty ? crop : "${crop}___$diseaseId";
  }

  Future<ScanResult> scan({
    required Uint8List imageBytes,
    String? cropHint,
  }) async {
    try {
      await _ensureLoaded();
      final interpreter = _interpreter;
      if (interpreter == null || _labels.isEmpty) {
        throw StateError("model/labels not loaded");
      }

      final decoded = img.decodeImage(imageBytes);
      if (decoded == null) throw StateError("could not decode image");
      // Bilinear to match training-time tf.image resize (default nearest
      // neighbour aliasing measurably shifts borderline predictions).
      final resized = img.copyResize(
        decoded,
        width: 224,
        height: 224,
        interpolation: img.Interpolation.linear,
      );

      // Flip-TTA: average probabilities over the original and horizontally
      // flipped image. Verified in Python: fixes borderline disease swaps
      // (e.g. corn rust) and lowers confidence on wrong guesses.
      final probs = _average(
        _runOnce(interpreter, resized),
        _runOnce(interpreter, img.flipHorizontal(resized)),
      );

      final order = List<int>.generate(_labels.length, (idx) => idx)
        ..sort((a, b) => probs[b].compareTo(probs[a]));
      return _toResult(probs, order, cropHint);
    } catch (e) {
      debugPrint("CropDoc detection fallback (stub): $e");
      final label = (cropHint != null && cropHint.isNotEmpty) ? cropHint : "Unknown";
      return ScanResult(
        scanId: "stub-${DateTime.now().millisecondsSinceEpoch}",
        unsure: true,
        predictions: [Prediction(label: label, confidence: 0.0)],
        modelVersion: "stub (model unavailable)",
        timestamp: DateTime.now(),
      );
    }
  }

  List<double> _runOnce(tfl.Interpreter interpreter, img.Image image) {
    final input = Float32List(1 * 224 * 224 * 3);
    var i = 0;
    for (var y = 0; y < 224; y++) {
      for (var x = 0; x < 224; x++) {
        final pixel = image.getPixel(x, y);
        // RAW [0,255]: normalization is baked into this model (see class doc).
        input[i++] = pixel.r.toDouble();
        input[i++] = pixel.g.toDouble();
        input[i++] = pixel.b.toDouble();
      }
    }
    final output = Float32List(_labels.length).reshape([1, _labels.length]);
    // Must pass a rank-4 nested list: a flat list makes tflite_flutter
    // resize the input tensor to rank-1 and the model's PAD op fails.
    interpreter.run(input.reshape([1, 224, 224, 3]), output);
    final scores = (output[0] as List).cast<num>().map((e) => e.toDouble()).toList();
    var top = scores.reduce(math.max);
    if (top < 0 || top > 1) {
      var sum = 0.0;
      for (final s in scores) {
        sum += math.exp(s);
      }
      return scores.map((s) => math.exp(s) / sum).toList();
    }
    return scores;
  }

  List<double> _average(List<double> a, List<double> b) =>
      [for (var i = 0; i < a.length; i++) (a[i] + b[i]) / 2];

  /// Aggregate class probabilities per crop for transparent plant ID.
  List<Prediction> _cropDistribution(List<double> scores) {
    final sums = <String, double>{};
    for (var i = 0; i < _labels.length; i++) {
      final id = labelToId(_labels[i]);
      final crop = id.contains("___") ? id.split("___").first : id;
      final display = crop.replaceAll("_", " ").replaceAll(",", "").trim();
      sums[display] = (sums[display] ?? 0) + scores[i];
    }
    final entries = sums.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return [
      for (final e in entries.take(3))
        Prediction(label: e.key, confidence: e.value.clamp(0.0, 1.0)),
    ];
  }

  /// Normalize a crop name for matching: "Corn (maize)" / "Corn_(maize)" /
  /// "Pepper, bell" / "Pepper Bell" all collapse consistently.
  static String _normCrop(String s) => s
      .replaceAll("(", "")
      .replaceAll(")", "")
      .replaceAll(",", "")
      .replaceAll("_", " ")
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r"\s+"), "_");

  ScanResult _toResult(List<double> scores, List<int> order, String? cropHint) {
    var ranked = order;
    // Crop selector: restrict ranking to the chosen crop when the model is
    // reasonably confident within it (improves accuracy by removing
    // cross-crop confusions, spec v2). Falls back to global ranking.
    if (cropHint != null && cropHint.isNotEmpty && cropHint != "Auto") {
      final hint = _normCrop(cropHint);
      final restricted = [
        for (var i = 0; i < _labels.length; i++)
          if (_normCrop(labelToId(_labels[i]).split("___").first) == hint) i
      ]..sort((a, b) => scores[b].compareTo(scores[a]));
      if (restricted.isNotEmpty && scores[restricted.first] >= unsureThreshold) {
        ranked = restricted;
      }
    }
    final predictions = <Prediction>[];
    for (var k = 0; k < ranked.length && k < 3; k++) {
      final idx = ranked[k];
      predictions.add(
        Prediction(label: labelToId(_labels[idx]), confidence: scores[idx]),
      );
    }
    final top = predictions.first.confidence;
    return ScanResult(
      scanId: "local-${DateTime.now().millisecondsSinceEpoch}",
      unsure: top < unsureThreshold,
      predictions: predictions,
      cropPredictions: _cropDistribution(scores),
      modelVersion: modelVersion,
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
          http.MultipartFile.fromBytes(
        "image",
        imageBytes,
        contentType: http.MediaType("image", "jpeg"),
      ));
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
