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
    final pretty = label.replaceAll("___", " — ").replaceAll("_", " ");
    final unsure = result.unsure || confidence < 0.4;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: unsure ? const Color(0xFFFFF3E0) : const Color(0xFFE3F2E1),
          child: Icon(
            unsure ? Icons.help_outline : Icons.eco,
            color: unsure ? const Color(0xFFE65100) : const Color(0xFF2E7D32),
          ),
        ),
        title: Text(pretty, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(
          "${(confidence * 100).toStringAsFixed(1)}% confidence · "
          "${result.timestamp.toLocal().toString().split(".").first}",
        ),
        trailing: IconButton(
          icon: const Icon(Icons.delete_outline),
          onPressed: onDelete,
        ),
        onTap: onTap,
      ),
    );
  }
}
