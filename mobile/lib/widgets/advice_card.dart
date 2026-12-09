import "dart:convert";

import "package:flutter/material.dart";
import "package:flutter/services.dart" show rootBundle;

import "../models/scan_result.dart";

/// Advice card shown on the result screen. Primary source: bundled
/// assets/disease_management.json (per-class management bullets, from the
/// CropGuard MIT repo — same source as the model). Falls back to built-in
/// organic-first rules when an entry is missing. Chemical items always carry
/// the label-directions + protective-gear warning (spec §2.4).
class AdviceCard extends StatefulWidget {
  final ScanResult result;

  const AdviceCard({super.key, required this.result});

  @override
  State<AdviceCard> createState() => _AdviceCardState();
}

class _AdviceCardState extends State<AdviceCard> {
  Map<String, dynamic>? _management;
  bool _loaded = false;

  String get _label => widget.result.predictions.isNotEmpty
      ? widget.result.predictions.first.label
      : "Unknown";

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final text = await rootBundle.loadString("assets/disease_management.json");
      final decoded = jsonDecode(text) as Map<String, dynamic>;
      if (mounted) {
        setState(() {
          _management = decoded;
          _loaded = true;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loaded = true);
    }
  }

  bool get _isBlight {
    final l = _label.toLowerCase();
    return l.contains("late_blight") || l.contains("early_blight");
  }

  bool get _isBacterial => _label.toLowerCase().contains("bacterial");

  bool get _isVirusOrPest {
    final l = _label.toLowerCase();
    return l.contains("virus") || l.contains("mites");
  }

  List<String> get _fallbackActions {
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
      "Organic/cultural options first; chemical only as last resort.",
    ];
  }

  List<String> get _actions {
    final entry = _management?[_label] as Map<String, dynamic>?;
    final mgmt = entry?["management"];
    if (mgmt is List && mgmt.isNotEmpty) {
      return mgmt.map((e) => e.toString()).toList();
    }
    return _fallbackActions;
  }

  @override
  Widget build(BuildContext context) {
    final entry = _management?[_label] as Map<String, dynamic>?;
    final diseaseName = entry?["disease"]?.toString();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              diseaseName != null ? "What to do now — $diseaseName" : "What to do now",
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            if (!_loaded)
              const Text("Loading advice...")
            else
              for (final action in _actions)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text("• $action"),
                ),
            const SizedBox(height: 8),
            const Text(
              "Follow the product label for dose/interval and wear gloves/mask "
              "and protective gear. If more than ~25% of plants are affected or "
              "it is spreading fast, contact your local agriculture officer / KVK. "
              "Kisan Call Centre: 1800-180-1551 (verify before use).",
              style: TextStyle(fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}
