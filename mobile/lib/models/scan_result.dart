class ScanResult {
  final String scanId;
  final bool unsure;
  final List<Prediction> predictions;

  /// Aggregated per-crop probabilities (label = crop display name), top crops
  /// first — makes "which plant" transparent even when the exact disease is
  /// uncertain.
  final List<Prediction> cropPredictions;
  final String modelVersion;
  final DateTime timestamp;

  ScanResult({
    required this.scanId,
    required this.unsure,
    required this.predictions,
    this.cropPredictions = const [],
    required this.modelVersion,
    required this.timestamp,
  });
}

class Prediction {
  final String label;
  final double confidence;

  Prediction({required this.label, required this.confidence});
}
