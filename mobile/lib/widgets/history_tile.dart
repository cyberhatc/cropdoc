import "package:flutter/material.dart";

import "../models/scan_result.dart";

/// A single scan history entry row (used by HistoryScreen in Phase 6).
class HistoryTile extends StatelessWidget {
  final ScanResult result;

  const HistoryTile({super.key, required this.result});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: const Icon(Icons.eco),
      title: Text(result.predictions.first.label),
      subtitle: Text(
        "Confidence: ${(result.predictions.first.confidence * 100).toStringAsFixed(1)}%",
      ),
      trailing: IconButton(
        icon: const Icon(Icons.delete),
        onPressed: () {},
      ),
    );
  }
}
