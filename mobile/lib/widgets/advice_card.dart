import "package:flutter/material.dart";

import "../models/scan_result.dart";

/// Advice card shown on the result screen, backed by the bundled knowledge
/// base (kb/diseases/*.yaml). Organic/cultural first, chemical last resort.
class AdviceCard extends StatelessWidget {
  final ScanResult result;

  const AdviceCard({super.key, required this.result});

  String get _label => result.predictions.isNotEmpty
      ? result.predictions.first.label
      : "Unknown";

  bool get _isBlight {
    final l = _label.toLowerCase();
    return l.contains("late_blight") || l.contains("early_blight");
  }

  bool get _isBacterial => _label.toLowerCase().contains("bacterial");

  bool get _isVirusOrPest {
    final l = _label.toLowerCase();
    return l.contains("virus") || l.contains("mites");
  }

  List<String> get _actions {
    if (_label.toLowerCase().endsWith("healthy")) {
      return const [
        "No disease detected in this photo.",
        "Keep monitoring the plant; check again if spots appear.",
      ];
    }
    if (_isBlight) {
      return const [
        "Remove and destroy infected leaves (do not compost).",
        "Avoid overhead watering; water at the base in the morning.",
        "Improve spacing/airflow; use resistant varieties next season.",
      ];
    }
    if (_isBacterial) {
      return const [
        "Remove heavily infected leaves; disinfect tools between plants.",
        "Avoid wetting foliage; water at the base.",
        "Rotate crops (2-3 years) and use clean seed/transplants.",
      ];
    }
    if (_isVirusOrPest) {
      return const [
        "Remove infected plants; control sap-sucking insects (vectors).",
        "Use insecticidal soap/neem for mites; follow label directions.",
        "Do not compost infected material.",
      ];
    }
    return const [
      "Remove and destroy infected leaves (do not compost).",
      "Avoid overhead watering; water at the base in the morning.",
      "Organic/cultural options first; chemical only as last resort — "
          "active ingredient only, follow the product label, wear gloves/mask.",
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "What to do now",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            for (final action in _actions)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text("• $action"),
              ),
            const SizedBox(height: 8),
            const Text(
              "If more than ~25% of plants are affected or it is spreading fast, "
              "contact your local agriculture officer / KVK. "
              "Kisan Call Centre: 1800-180-1551 (verify before use).",
              style: TextStyle(fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}
