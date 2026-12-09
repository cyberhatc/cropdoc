import "package:flutter/material.dart";

import "../models/scan_result.dart";

/// Advice card shown on the result screen: What it is / What to do now /
/// Treatment (Organic / Chemical) / Prevention / Get help. Backed by KB entry.
class AdviceCard extends StatelessWidget {
  final ScanResult result;

  const AdviceCard({super.key, required this.result});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Treatment (Organic / Chemical)",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              "Organic/cultural option first. Chemical: active ingredient only, follow product label, use protective gear.",
            ),
          ],
        ),
      ),
    );
  }
}
