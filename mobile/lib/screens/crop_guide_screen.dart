import "package:flutter/material.dart";

/// Offline crop guide: diseases the bundled model can detect (see
/// assets/Labels.txt), grouped by crop. Full advice lives in kb/diseases/*.yaml.
class CropGuideScreen extends StatelessWidget {
  const CropGuideScreen({super.key});

  static const Map<String, List<String>> _guide = {
    "Pepper Bell": ["Bacterial Spot", "Healthy"],
    "Potato": ["Early Blight", "Healthy", "Late Blight"],
    "Tomato": [
      "Bacterial Spot",
      "Early Blight",
      "Healthy",
      "Late Blight",
      "Leaf Mold",
      "Septoria Leaf Spot",
      "Spotted Spider Mites",
      "Target Spot",
      "Mosaic Virus",
      "Yellow Leaf Curl Virus",
    ],
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Crop Guide")),
      body: ListView(
        children: [
          for (final entry in _guide.entries) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
              child: Text(
                entry.key,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
            ),
            for (final disease in entry.value)
              Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: ListTile(
                  leading: Icon(
                    disease == "Healthy" ? Icons.check_circle : Icons.bug_report,
                    color: disease == "Healthy" ? Colors.green : Colors.amber.shade800,
                  ),
                  title: Text(disease),
                  subtitle: Text(
                    disease == "Healthy"
                        ? "No disease detected — keep monitoring."
                        : "Tap Scan Plant and photograph an affected leaf to check.",
                  ),
                ),
              ),
          ],
          const Padding(
            padding: EdgeInsets.all(24.0),
            child: Text(
              "Supported crops: Pepper Bell, Potato, Tomato. "
              "More crops are added as the model is retrained on field data.",
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ),
        ],
      ),
    );
  }
}
