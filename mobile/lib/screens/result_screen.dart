import "dart:convert";
import "dart:typed_data";

import "package:flutter/material.dart";
import "package:flutter/services.dart" show rootBundle;
import "package:http/http.dart" as http;
import "package:url_launcher/url_launcher.dart";

import "../models/scan_result.dart";
import "../services/history_service.dart";
import "../services/pdf_service.dart";
import "../services/tts_service.dart";
import "../widgets/advice_card.dart";
import "../widgets/grad_cam_overlay.dart";
import "camera_screen.dart";

/// Result screen: scanned photo, disease name, confidence bar, unsure handling,
/// advice card, and actions (read aloud / save / share PDF / feedback).
class ResultScreen extends StatefulWidget {
  final ScanResult result;

  /// The leaf photo that was scanned (shown as thumbnail / Grad-CAM base).
  final Uint8List? imageBytes;

  const ResultScreen({super.key, required this.result, this.imageBytes});

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  final TtsService _tts = TtsService();
  final HistoryService _history = HistoryService();
  final PdfService _pdf = PdfService();
  bool _busy = false;
  List<String> _planSteps = const [];
  final Set<int> _planDone = {};
  String? _trendText;

  @override
  void initState() {
    super.initState();
    _loadPlanAndTrend();
  }

  Future<List<String>> _defaultSteps() async {
    try {
      final raw = await rootBundle.loadString("assets/disease_management.json");
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final entry = decoded[_topLabel] as Map<String, dynamic>?;
      final mgmt = entry?["management"];
      if (mgmt is List && mgmt.isNotEmpty) {
        return mgmt.take(6).map((e) => e.toString()).toList();
      }
    } catch (_) {}
    return const [
      "Remove and destroy infected leaves (do not compost)",
      "Water at the base in the morning; keep leaves dry",
      "Improve spacing and airflow around plants",
      "Re-scan this plant in 3–5 days to check recovery",
    ];
  }

  Future<void> _loadPlanAndTrend() async {
    // Recovery plan (persisted per scan; local fallback when DB unavailable).
    try {
      final plan = await _history.getPlan(widget.result.scanId);
      if (plan != null) {
        if (mounted) {
          setState(() {
            _planSteps = plan.steps;
            _planDone
              ..clear()
              ..addAll(plan.done);
          });
        }
      } else {
        final steps = await _defaultSteps();
        await _history.savePlan(widget.result.scanId, steps);
        if (mounted) setState(() => _planSteps = steps);
      }
    } catch (_) {
      final steps = await _defaultSteps();
      if (mounted) setState(() => _planSteps = steps);
    }
    // Trend vs previous scan of the same crop.
    try {
      final all = await _history.getAll();
      ScanResult? prev;
      for (final r in all) {
        if (r.scanId == widget.result.scanId) continue;
        final crop = r.predictions.isNotEmpty
            ? r.predictions.first.label.split("___").first
            : "";
        if (crop == _topLabel.split("___").first) {
          prev = r;
          break;
        }
      }
      if (prev != null && mounted) {
        final p = prev;
        final days = DateTime.now().difference(p.timestamp).inDays;
        final when = days <= 0 ? "today" : days == 1 ? "yesterday" : "$days days ago";
        final prevConf = p.predictions.isNotEmpty ? p.predictions.first.confidence : 0.0;
        final prevLabel = p.predictions.isNotEmpty ? pretty(p.predictions.first.label) : "Unknown";
        setState(() {
          _trendText =
              "Last scan ($when): $prevLabel "
              "${(prevConf * 100).toStringAsFixed(0)}% → now ${(_topConfidence * 100).toStringAsFixed(0)}%";
        });
      }
    } catch (_) {}
  }

  Future<void> _toggleStep(int index, bool done) async {
    setState(() => done ? _planDone.add(index) : _planDone.remove(index));
    try {
      await _history.setStepDone(widget.result.scanId, index, done);
    } catch (_) {}
  }

  List<String> get _careTips {
    final l = _topLabel.toLowerCase();
    if (l.endsWith("healthy")) {
      return const [
        "Water at the base in the morning",
        "Mulch around the plant to retain moisture",
        "Feed with balanced fertilizer based on a soil test (ask KVK)",
        "Check leaves weekly for new spots",
      ];
    }
    if (l.contains("virus") || l.contains("mites")) {
      return const [
        "Control sap-sucking insects (aphids/whitefly) that spread virus",
        "Remove infected plants promptly — do not compost",
        "Wash hands and tools after handling diseased plants",
      ];
    }
    if (l.contains("bacterial")) {
      return const [
        "Disinfect pruning tools between plants",
        "Avoid touching wet foliage; work when plants are dry",
        "Remove infected debris from the field",
      ];
    }
    return const [
      "Water at the base in the morning — keep leaves dry",
      "Improve spacing and airflow between plants",
      "Remove fallen infected leaves from the soil",
      "Mulch to stop rain splash onto leaves",
    ];
  }

  String get _topLabel =>
      widget.result.predictions.isNotEmpty
          ? widget.result.predictions.first.label
          : "Unknown";

  /// "Tomato___Late_blight" -> "Tomato — Late blight" for display.
  static String pretty(String id) =>
      id.replaceAll("___", " — ").replaceAll("_", " ");
  double get _topConfidence =>
      widget.result.predictions.isNotEmpty
          ? widget.result.predictions.first.confidence
          : 0.0;

  Color _confidenceColor(double confidence) {
    if (confidence >= 0.7) return Colors.green;
    if (confidence >= 0.4) return Colors.amber;
    return Colors.red;
  }

  String get _cropDisplay {
    final crop = _topLabel.contains("___") ? _topLabel.split("___").first : _topLabel;
    return crop.replaceAll("_", " ").replaceAll(",", "");
  }

  ({String label, Color bg, Color fg}) get _severity {
    final l = _topLabel.toLowerCase();
    if (l.endsWith("healthy")) {
      return (label: "Severity: Low", bg: const Color(0xFFE8F5E9), fg: const Color(0xFF2E7D32));
    }
    if (l.contains("late_blight") || l.contains("virus") || l.contains("haunglongbing")) {
      return (label: "Severity: High", bg: const Color(0xFFFFEBEE), fg: const Color(0xFFC62828));
    }
    return (label: "Severity: Medium", bg: const Color(0xFFFFF3E0), fg: const Color(0xFFE65100));
  }

  Future<void> _callHelpline() async {
    final uri = Uri.parse("tel:18001801551");
    try {
      if (!await launchUrl(uri)) {
        _snack("Could not open dialer — Kisan Call Centre: 1800-180-1551");
      }
    } catch (_) {
      _snack("Could not open dialer — Kisan Call Centre: 1800-180-1551");
    }
  }

  void _retake() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const CameraScreen()),
    );
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _readAloud() async {
    var text = widget.result.unsure
        ? "I am not sure which plant or disease this is. Retake the photo closer "
            "to one leaf in good light, or consult an agriculture officer."
        : "Plant: $_cropDisplay. This is ${pretty(_topLabel)}, confidence "
            "${(_topConfidence * 100).toStringAsFixed(0)} percent.";
    try {
      final raw = await rootBundle.loadString("assets/disease_management.json");
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final entry = decoded[_topLabel] as Map<String, dynamic>?;
      final mgmt = entry?["management"];
      if (mgmt is List && mgmt.isNotEmpty) {
        final bullets = mgmt.take(3).map((e) => e.toString()).join(". ");
        text += " Recommendations: $bullets.";
      }
    } catch (_) {
      // Advice is on screen anyway; voice is best-effort.
    }
    await _tts.speak(text);
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    try {
      await _history.save(widget.result);
      _snack("Saved to My History");
    } catch (e) {
      _snack("Could not save: $e");
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sharePdf() async {
    setState(() => _busy = true);
    try {
      await _pdf.shareReport(
        result: widget.result,
        adviceSummary:
            "Remove and destroy infected leaves (do not compost). "
            "Avoid overhead watering; water at the base in the morning. "
            "Organic/cultural options first; if chemicals are needed, follow "
            "the product label and use protective gear.",
      );
    } catch (e) {
      _snack("Could not create PDF: $e");
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openFeedback() async {
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text("Was this correct?"),
        content: Text("CropDoc said: ${pretty(_topLabel)}"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text("Wrong"),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text("Correct"),
          ),
        ],
      ),
    );
    if (confirmed == null) return;
    try {
      await http
          .post(
            Uri.parse("http://10.0.2.2:8000/api/v1/feedback"),
            headers: {"Content-Type": "application/json"},
            body: jsonEncode({
              "scan_id": widget.result.scanId,
              "is_correct": confirmed,
              "correct_label": confirmed ? _topLabel : null,
            }),
          )
          .timeout(const Duration(seconds: 5));
    } catch (_) {
      // Offline is fine — feedback is best-effort, local result still saved.
    }
    messenger.showSnackBar(const SnackBar(content: Text("Thanks for your feedback")));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Diagnosis")),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.imageBytes != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: GradCamOverlay(
                    child: Image.memory(
                      widget.imageBytes!,
                      fit: BoxFit.cover,
                      height: 220,
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              // Plant identification card — which plant, and its health status.
              Card(
                color: const Color(0xFFE8F5E9),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      const CircleAvatar(
                        radius: 24,
                        backgroundColor: Color(0xFF2E7D32),
                        child: Icon(Icons.eco, color: Colors.white, size: 26),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text("PLANT IDENTIFIED",
                                style: TextStyle(fontSize: 11, letterSpacing: 1.2, color: Colors.black54, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 2),
                            Text(
                              _topLabel == "Unknown" ? "Unknown plant" : _cropDisplay,
                              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              widget.result.unsure
                                  ? "Not sure — photo unclear, retake advised"
                                  : _topLabel.toLowerCase().endsWith("healthy")
                                      ? "Healthy — no disease detected"
                                      : "Diseased — see recommended treatment below",
                              style: const TextStyle(fontSize: 13, color: Colors.black54),
                            ),
                            if (widget.result.cropPredictions.length > 1)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  "Crop match: ${widget.result.cropPredictions.map((p) => "${p.label} ${(p.confidence * 100).toStringAsFixed(0)}%").join(" · ")}",
                                  style: const TextStyle(fontSize: 12, color: Colors.black54),
                                ),
                              ),
                            if (_trendText != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  _trendText!,
                                  style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF2E7D32)),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (widget.result.unsure) ...[
                const Icon(Icons.help_outline, size: 64, color: Colors.amber),
                const SizedBox(height: 12),
                const Text(
                  "I'm not sure",
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                const Text(
                  "Retake the photo closer to one leaf in good light, or consult an agriculture officer.",
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: _retake,
                    icon: const Icon(Icons.camera_alt),
                    label: const Text("Retake Photo"),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  "Tips: one leaf fills the frame • daylight, no shadow • 15–20 cm away • tap to focus",
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: Colors.black54),
                ),
                if (widget.result.predictions.length > 1) ...[
                  const SizedBox(height: 12),
                  const Text("Closest matches:", textAlign: TextAlign.center),
                  for (final p in widget.result.predictions)
                    Text(
                      "${pretty(p.label)} (${(p.confidence * 100).toStringAsFixed(1)}%)",
                      textAlign: TextAlign.center,
                    ),
                ],
              ] else ...[
                Text(
                  pretty(_topLabel),
                  style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Chip(
                      avatar: const Icon(Icons.eco, size: 16, color: Color(0xFF2E7D32)),
                      label: Text(_cropDisplay,
                          style: const TextStyle(
                              color: Color(0xFF1B5E20), fontWeight: FontWeight.w600)),
                      backgroundColor: const Color(0xFFE8F5E9),
                      side: BorderSide.none,
                    ),
                    const SizedBox(width: 8),
                    Chip(
                      avatar: Icon(Icons.speed, size: 16, color: _severity.fg),
                      label: Text(_severity.label,
                          style: TextStyle(color: _severity.fg, fontWeight: FontWeight.w600)),
                      backgroundColor: _severity.bg,
                      side: BorderSide.none,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text("Confidence", textAlign: TextAlign.center),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: _topConfidence.clamp(0.0, 1.0),
                  minHeight: 12,
                  backgroundColor: Colors.grey.shade300,
                  color: _confidenceColor(_topConfidence),
                ),
                const SizedBox(height: 8),
                Text(
                  "${(_topConfidence * 100).toStringAsFixed(1)}%",
                  textAlign: TextAlign.center,
                ),
                if (widget.result.predictions.length > 1) ...[
                  const SizedBox(height: 12),
                  const Text("Could also be...", textAlign: TextAlign.center),
                  for (final p in widget.result.predictions.skip(1))
                    Text(
                      "${pretty(p.label)} (${(p.confidence * 100).toStringAsFixed(1)}%)",
                      textAlign: TextAlign.center,
                    ),
                ],
              ],
              const SizedBox(height: 24),
              AdviceCard(result: widget.result),
              const SizedBox(height: 12),
              // Recovery plan: persisted checklist built from the same real
              // management steps shown above.
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.checklist, color: Color(0xFF2E7D32)),
                          SizedBox(width: 8),
                          Text("My recovery plan",
                              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                        ],
                      ),
                      const SizedBox(height: 4),
                      const Text("Tick steps off as you do them — saved on this phone. Re-scan in 3–5 days to check progress.",
                          style: TextStyle(fontSize: 12, color: Colors.black54)),
                      const SizedBox(height: 10),
                      if (_planSteps.isEmpty)
                        const Text("Loading plan…")
                      else ...[
                        LinearProgressIndicator(
                          value: _planSteps.isEmpty
                              ? 0
                              : _planDone.length / _planSteps.length,
                          minHeight: 8,
                          backgroundColor: Colors.grey.shade200,
                          color: const Color(0xFF2E7D32),
                        ),
                        const SizedBox(height: 4),
                        Text("${_planDone.length} of ${_planSteps.length} steps done",
                            style: const TextStyle(fontSize: 12, color: Colors.black54)),
                        for (var i = 0; i < _planSteps.length; i++)
                          CheckboxListTile(
                            dense: true,
                            controlAffinity: ListTileControlAffinity.leading,
                            value: _planDone.contains(i),
                            activeColor: const Color(0xFF2E7D32),
                            title: Text(
                              _planSteps[i],
                              style: TextStyle(
                                fontSize: 14,
                                decoration: _planDone.contains(i)
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                            onChanged: (v) => _toggleStep(i, v ?? false),
                          ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              // Everyday care tips for recovery (general agronomy by type).
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.energy_savings_leaf, color: Color(0xFF2E7D32)),
                          SizedBox(width: 8),
                          Text("Care tips to help it recover",
                              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                        ],
                      ),
                      const SizedBox(height: 10),
                      for (final tip in _careTips)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(Icons.check_circle_outline,
                                  size: 18, color: Color(0xFF2E7D32)),
                              const SizedBox(width: 8),
                              Expanded(child: Text(tip, style: const TextStyle(fontSize: 14))),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFE3F2E1),
                    child: Icon(Icons.support_agent, color: Color(0xFF2E7D32)),
                  ),
                  title: const Text("Talk to an agriculture expert",
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: const Text("Kisan Call Centre — 1800-180-1551 (free)"),
                  trailing: FilledButton(
                    onPressed: _callHelpline,
                    child: const Text("Call"),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                "Model: ${widget.result.modelVersion}",
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11, color: Colors.grey),
              ),
              const SizedBox(height: 8),
              const Text(
                "This is an AI-assisted suggestion, not a guaranteed diagnosis. For serious cases consult a local agriculture expert.",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _busy ? null : _readAloud,
                      icon: const Icon(Icons.volume_up),
                      label: const Text("Read aloud"),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _busy ? null : _save,
                      icon: const Icon(Icons.save),
                      label: const Text("Save"),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _busy ? null : _sharePdf,
                      icon: const Icon(Icons.picture_as_pdf),
                      label: const Text("Share PDF"),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _busy ? null : _openFeedback,
                      icon: const Icon(Icons.flag),
                      label: const Text("Feedback"),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
