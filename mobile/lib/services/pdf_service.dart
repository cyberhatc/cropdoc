import "dart:io";
import "dart:typed_data";

import "package:flutter/foundation.dart";
import "package:path_provider/path_provider.dart";
import "package:pdf/pdf.dart";
import "package:share_plus/share_plus.dart";
import "package:cross_file/cross_file.dart";

import "../models/scan_result.dart";

/// PDF export of a diagnosis report (Phase 7): disease + confidence + advice summary.
/// Generates a shareable PDF report via package:pdf + share_plus.
class PdfService {
  Future<void> shareReport({
    required ScanResult result,
    required String adviceSummary,
  }) async {
    final doc = pw.Document();
    doc.pageBuilder = (
      pageFormat,
      page,
    ) => page
          ..addPage(
            pw.Container(
              child: pw.Column(
                children: [
                  pw.Text(
                    "CropDoc Diagnosis Report",
                    style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold),
                  ),
                  pw.SizedBox(height: 12),
                  pw.Text("Disease: ${result.predictions.first.label}"),
                  pw.Text(
                      "Confidence: ${(result.predictions.first.confidence * 100).toStringAsFixed(1)}%"),
                  if (result.unsure) pw.Text("Status: I'm not sure"),
                  pw.SizedBox(height: 16),
                  pw.Text("Advice: $adviceSummary"),
                  pw.SizedBox(height: 32),
                  pw.Text(
                    "This is an AI-assisted suggestion, not a guaranteed diagnosis.",
                    style: pw.TextStyle(fontSize: 10, color: PdfColors.grey600),
                  ),
                ],
              ),
            ),
          );

    final bytes = await doc.save();

    final dir = await getTemporaryDirectory();
    final file = File("${dir.path}/cropdoc_report.pdf");
    await file.writeAsBytes(bytes);

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, bytes: bytes)],
        subject: "CropDoc Diagnosis Report",
      ),
    );
  }
}
