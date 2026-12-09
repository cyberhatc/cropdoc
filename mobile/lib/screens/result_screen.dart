import "dart:convert";
import "dart:typed_data";

import "package:flutter/material.dart";
import "package:http/http.dart" as http;

import "../models/scan_result.dart";
import "../services/history_service.dart";
import "../services/pdf_service.dart";
import "../services/tts_service.dart";
import "../widgets/advice_card.dart";
import "../widgets/grad_cam_overlay.dart";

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

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _readAloud() async {
    final text = widget.result.unsure
        ? "I am not sure. Retake the photo closer to one leaf in good light, "
            "or consult an agriculture officer."
        : "This is ${pretty(_topLabel)}, confidence "
            "${(_topConfidence * 100).toStringAsFixed(0)} percent.";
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
                if (widget.result.predictions.length > 1) ...[
                  const SizedBox(height: 12),
                  Text(
                    "Closest guess: ${pretty(_topLabel)} "
                    "(${(_topConfidence * 100).toStringAsFixed(1)}%)",
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.grey),
                  ),
                ],
              ] else ...[
                Text(
                  pretty(_topLabel),
                  style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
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
