import "dart:io";

import "package:path_provider/path_provider.dart";
import "package:pdf/pdf.dart" as pw;
import "package:share_plus/share_plus.dart";

import "../models/scan_result.dart";

/// PDF export of a diagnosis report: disease + confidence + advice summary.
/// Uses the low-level PdfDocument API from package:pdf, then shares via share_plus.
class PdfService {
  Future<void> shareReport({
    required ScanResult result,
    required String adviceSummary,
  }) async {
    final pdf = pw.PdfDocument();
    final page = pw.PdfPage(pdf, pageFormat: pw.PdfPageFormat.a4);
    final g = page.getGraphics();
    final font = g.defaultFont!;

    g.setColor(const pw.PdfColor(0, 0, 0));
    g.drawString(font, 22, "CropDoc Diagnosis Report", 40, 780);
    final prettyLabel = result.predictions.first.label
        .replaceAll("___", " - ")
        .replaceAll("_", " ");
    g.drawString(font, 14, "Disease: $prettyLabel", 40, 740);
    g.drawString(
      font,
      14,
      "Confidence: ${(result.predictions.first.confidence * 100).toStringAsFixed(1)}%",
      40,
      715,
    );
    if (result.unsure) {
      g.drawString(font, 14, "Status: I'm not sure", 40, 690);
    }

    // Word-wrap the advice summary into short lines.
    final words = adviceSummary.split(" ");
    final lines = <String>[];
    var current = "";
    for (final w in words) {
      if ("$current $w".trim().length > 72 && current.isNotEmpty) {
        lines.add(current);
        current = w;
      } else {
        current = "$current $w".trim();
      }
    }
    if (current.isNotEmpty) lines.add(current);

    var y = 660.0;
    g.drawString(font, 14, "Advice:", 40, y);
    y -= 20;
    for (final line in lines) {
      g.drawString(font, 12, line, 40, y);
      y -= 16;
    }

    g.setColor(const pw.PdfColor(0.4, 0.4, 0.4));
    g.drawString(
      font,
      10,
      "This is an AI-assisted suggestion, not a guaranteed diagnosis.",
      40,
      60,
    );

    final bytes = await pdf.save();

    final dir = await getTemporaryDirectory();
    final file = File("${dir.path}/cropdoc_report.pdf");
    await file.writeAsBytes(bytes);

    await Share.shareXFiles(
      [XFile(file.path, bytes: bytes)],
      subject: "CropDoc Diagnosis Report",
    );
  }
}
