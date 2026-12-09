class ScanResult {
  final String scanId;
  final bool unsure;
  final List<Prediction> predictions;
  final String modelVersion;
  final DateTime timestamp;

  ScanResult({
    required this.scanId,
    required this.unsure,
    required this.predictions,
    required this.modelVersion,
    required this.timestamp,
  });
}

class Prediction {
  final String label;
  final double confidence;

  Prediction({required this.label, required this.confidence});
}
