import "package:flutter/material.dart";

import "../models/scan_result.dart";

/// A single scan history entry row.
class HistoryTile extends StatelessWidget {
  final ScanResult result;
  final VoidCallback? onDelete;
  final VoidCallback? onTap;

  const HistoryTile({super.key, required this.result, this.onDelete, this.onTap});

  @override
  Widget build(BuildContext context) {
    final label = result.predictions.isNotEmpty
        ? result.predictions.first.label
        : "Unknown";
    final confidence = result.predictions.isNotEmpty
        ? result.predictions.first.confidence
        : 0.0;
    return ListTile(
      leading: const Icon(Icons.eco),
      title: Text(label.replaceAll("___", " — ").replaceAll("_", " ")),
      subtitle: Text(
        "Confidence: ${(confidence * 100).toStringAsFixed(1)}% · "
        "${result.timestamp.toLocal().toString().split(".").first}",
      ),
      trailing: IconButton(
        icon: const Icon(Icons.delete),
        onPressed: onDelete,
      ),
      onTap: onTap,
    );
  }
}
