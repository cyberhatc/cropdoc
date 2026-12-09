import "package:flutter/material.dart";

/// Offline crop guide: every crop/disease the bundled 38-class model detects
/// (see assets/Labels.txt + models/model_card.md), grouped by crop.
class CropGuideScreen extends StatelessWidget {
  const CropGuideScreen({super.key});

  static const Map<String, List<String>> _guide = {
    "Apple": ["Apple scab", "Black rot", "Cedar apple rust", "Healthy"],
    "Blueberry": ["Healthy"],
    "Cherry": ["Powdery mildew", "Healthy"],
    "Corn (Maize)": [
      "Cercospora leaf spot / Gray leaf spot",
      "Common rust",
      "Northern Leaf Blight",
      "Healthy",
    ],
    "Grape": [
      "Black rot",
      "Esca (Black Measles)",
      "Leaf blight (Isariopsis Leaf Spot)",
      "Healthy",
    ],
    "Orange": ["Haunglongbing (Citrus greening)"],
    "Peach": ["Bacterial spot", "Healthy"],
    "Pepper Bell": ["Bacterial spot", "Healthy"],
    "Potato": ["Early blight", "Late blight", "Healthy"],
    "Raspberry": ["Healthy"],
    "Soybean": ["Healthy"],
    "Squash": ["Powdery mildew"],
    "Strawberry": ["Leaf scorch", "Healthy"],
    "Tomato": [
      "Bacterial spot",
      "Early blight",
      "Late blight",
      "Leaf Mold",
      "Septoria leaf spot",
      "Spider mites (Two-spotted spider mite)",
      "Target Spot",
      "Tomato Yellow Leaf Curl Virus",
      "Tomato mosaic virus",
      "Healthy",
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
              "Supported crops (14): Apple, Blueberry, Cherry, Corn, Grape, "
              "Orange, Peach, Pepper Bell, Potato, Raspberry, Soybean, Squash, "
              "Strawberry, Tomato — 38 classes total. Lab-trained model: field "
              "accuracy is lower; always confirm serious cases with an expert.",
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ),
        ],
      ),
    );
  }
}
