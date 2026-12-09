import "package:flutter/material.dart";

import "../models/scan_result.dart";
import "../services/detection_service.dart";
import "../services/history_service.dart";
import "../services/tts_service.dart";
import "../services/pdf_service.dart";
import "../widgets/advice_card.dart";

/// Result screen: disease name, confidence bar, unsure handling, disclaimer.
/// Advice card + tabs come in Phase 7/6 polish; Phase 6 wires scan -> result flow.
class ResultScreen extends StatefulWidget {
  final ScanResult result;

  const ResultScreen({super.key, required this.result});

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  final TtsService _tts = TtsService();
  final HistoryService _history = HistoryService();
  final PdfService _pdf = PdfService();

  Color _confidenceColor(double confidence) {
    if (confidence >= 0.7) return Colors.green;
    if (confidence >= 0.4) return Colors.amber;
    return Colors.red;
  }

  Future<void> _readAloud() async {
    await _tts.speak(
      "This is ${widget.result.predictions.first.label}, "
      "confidence ${(widget.result.predictions.first.confidence * 100).toStringAsFixed(1)} percent.",
    );
  }

  Future<void> _save() async {
    await _history.save(widget.result);
  }

  Future<void> _openFeedback() async {
    // Feedback flow: "Wrong result? Tell us" -> backend /api/v1/feedback.
  }

  Future<void> _sharePdf() async {
    await _pdf.shareReport(
      result: widget.result,
      adviceSummary: "Treatment advice summary",
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Diagnosis")),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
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
              ] else ...[
                Text(
                  widget.result.predictions.first.label,
                  style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                const Text("Confidence", textAlign: TextAlign.center),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: widget.result.predictions.first.confidence,
                  minHeight: 12,
                  backgroundColor: Colors.grey.shade300,
                  color: _confidenceColor(widget.result.predictions.first.confidence),
                ),
                const SizedBox(height: 8),
                Text(
                  "${(widget.result.predictions.first.confidence * 100).toStringAsFixed(1)}%",
                  textAlign: TextAlign.center,
                ),
              ],
              const Spacer(),
              AdviceCard(result: widget.result),
              const SizedBox(height: 12),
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
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              ElevatedButton.icon(
                onPressed: _readAloud,
                icon: const Icon(Icons.volume_up),
                label: const Text("Read aloud"),
              ),
              ElevatedButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.save),
                label: const Text("Save"),
              ),
              ElevatedButton.icon(
                onPressed: _sharePdf,
                icon: const Icon(Icons.picture_as_pdf),
                label: const Text("Share PDF"),
              ),
              OutlinedButton.icon(
                onPressed: _openFeedback,
                icon: const Icon(Icons.flag),
                label: const Text("Feedback"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
