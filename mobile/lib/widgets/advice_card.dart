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

  /// Bullets that name a medicine/spray (active ingredients, verbatim from the
  /// source data — never invented, never dosed here). Everything else is a
  /// cultural action. Shown in their own section with the safety warning.
  static const List<String> _medicineKeywords = [
    "fungicide", "bactericide", "insecticide", "insecticidal", "sulfur",
    "sulphur", "copper", "spray", "chlorothalonil", "mancozeb", "captan",
    "myclobutanil", "mefenoxam", "strobilurin", "triazole", "propiconazole",
    "tebuconazole", "neem", "soap", "imidacloprid", "emamectin",
    "bordeaux", "herbicide", "metalaxyl", "azoxystrobin", "difenoconazole",
    "hexaconazole", "carbendazim", "thiram", "fosetyl", "pyrethrin",
  ];

  bool _isMedicine(String bullet) {
    final l = bullet.toLowerCase();
    return _medicineKeywords.any(l.contains);
  }

  /// Active-ingredient chips extracted verbatim from parentheticals in the
  /// source bullet, e.g. "(mefenoxam, chlorothalonil)" -> [mefenoxam, chlorothalonil].
  List<String> _ingredientsOf(String bullet) {
    final out = <String>[];
    for (final m in RegExp(r"\(([^)]+)\)").allMatches(bullet)) {
      for (final part in m.group(1)!.split(",")) {
        final t = part.trim();
        if (t.isNotEmpty && t.length <= 40) out.add(t);
      }
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final entry = _management?[_label] as Map<String, dynamic>?;
    final diseaseName = entry?["disease"]?.toString();
    final all = _actions;
    final medicines = all.where(_isMedicine).toList();
    final cultural = all.where((a) => !_isMedicine(a)).toList();
    final healthy = _label.toLowerCase().endsWith("healthy");

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(
                  radius: 18,
                  backgroundColor: Color(0xFFE3F2E1),
                  child: Icon(Icons.healing, color: Color(0xFF2E7D32), size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("Recommended treatment",
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      if (diseaseName != null)
                        Text(diseaseName,
                            style: const TextStyle(fontSize: 13, color: Colors.black54)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (!_loaded)
              const Text("Loading advice...")
            else ...[
              if (cultural.isNotEmpty)
                for (var i = 0; i < cultural.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(
                          radius: 12,
                          backgroundColor: const Color(0xFF2E7D32),
                          child: Text("${i + 1}",
                              style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                        ),
                        const SizedBox(width: 10),
                        Expanded(child: Text(cultural[i], style: const TextStyle(fontSize: 15))),
                      ],
                    ),
                  ),
              if (medicines.isEmpty && !healthy && _loaded)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF8E1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFFFE082)),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.science, size: 18, color: Color(0xFFEF6C00)),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          "No pesticide recommendation in the bundled knowledge base for "
                          "this disease. Do not spray blindly — ask your KVK / agriculture "
                          "officer what is approved locally.",
                          style: TextStyle(fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
              if (medicines.isNotEmpty && !healthy) ...[
                const SizedBox(height: 4),
                const Row(
                  children: [
                    Icon(Icons.science, size: 18, color: Color(0xFFEF6C00)),
                    SizedBox(width: 6),
                    Text("Which pesticide to use",
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  ],
                ),
                const SizedBox(height: 2),
                const Text("Active ingredients only — buy by ingredient name, not brand.",
                    style: TextStyle(fontSize: 12, color: Colors.black54)),
                const SizedBox(height: 8),
                for (final med in medicines)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF8E1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFFFE082)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.medical_services, size: 18, color: Color(0xFFEF6C00)),
                            const SizedBox(width: 8),
                            Expanded(child: Text(med, style: const TextStyle(fontSize: 14))),
                          ],
                        ),
                        if (_ingredientsOf(med).isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (final ing in _ingredientsOf(med))
                                Chip(
                                  label: Text(ing),
                                  backgroundColor: const Color(0xFFFFECB3),
                                  side: const BorderSide(color: Color(0xFFFFD54F)),
                                  labelStyle: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFFE65100)),
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF3E0),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFFFAB91)),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.warning_amber, size: 18, color: Color(0xFFE65100)),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          "Safety: follow the product label for dose, interval and pre-harvest days. "
                          "Wear gloves, mask and protective clothing. Try organic/cultural options first.",
                          style: TextStyle(fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
            const SizedBox(height: 10),
            const Text(
              "Spreading fast or more than ~25% of plants affected? Contact your "
              "local agriculture officer / KVK (Kisan Call Centre 1800-180-1551 — verify before use).",
              style: TextStyle(fontSize: 13, color: Colors.black54),
            ),
          ],
        ),
      ),
    );
  }
}
