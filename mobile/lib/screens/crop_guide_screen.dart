import "dart:convert";

import "package:flutter/material.dart";
import "package:flutter/services.dart" show rootBundle;

import "camera_screen.dart";

/// Offline crop guide: every crop/disease the bundled 38-class model detects.
/// Tap a disease for its real management advice (bundled
/// disease_management.json) and a shortcut to scan that crop.
class CropGuideScreen extends StatefulWidget {
  const CropGuideScreen({super.key});

  @override
  State<CropGuideScreen> createState() => _CropGuideScreenState();
}

class _CropGuideScreenState extends State<CropGuideScreen> {
  Map<String, dynamic>? _management;

  static const Map<String, List<(String, String)>> _guide = {
    "Apple": [
      ("Apple___Apple_scab", "Apple scab"),
      ("Apple___Black_rot", "Black rot"),
      ("Apple___Cedar_apple_rust", "Cedar apple rust"),
      ("Apple___healthy", "Healthy"),
    ],
    "Blueberry": [("Blueberry___healthy", "Healthy")],
    "Cherry": [
      ("Cherry_(including_sour)___Powdery_mildew", "Powdery mildew"),
      ("Cherry_(including_sour)___healthy", "Healthy"),
    ],
    "Corn (Maize)": [
      ("Corn_(maize)___Cercospora_leaf_spot Gray_leaf_spot", "Cercospora leaf spot / Gray leaf spot"),
      ("Corn_(maize)___Common_rust_", "Common rust"),
      ("Corn_(maize)___Northern_Leaf_Blight", "Northern Leaf Blight"),
      ("Corn_(maize)___healthy", "Healthy"),
    ],
    "Grape": [
      ("Grape___Black_rot", "Black rot"),
      ("Grape___Esca_(Black_Measles)", "Esca (Black Measles)"),
      ("Grape___Leaf_blight_(Isariopsis_Leaf_Spot)", "Leaf blight (Isariopsis Leaf Spot)"),
      ("Grape___healthy", "Healthy"),
    ],
    "Orange": [("Orange___Haunglongbing_(Citrus_greening)", "Haunglongbing (Citrus greening)")],
    "Peach": [
      ("Peach___Bacterial_spot", "Bacterial spot"),
      ("Peach___healthy", "Healthy"),
    ],
    "Pepper Bell": [
      ("Pepper,_bell___Bacterial_spot", "Bacterial spot"),
      ("Pepper,_bell___healthy", "Healthy"),
    ],
    "Potato": [
      ("Potato___Early_blight", "Early blight"),
      ("Potato___Late_blight", "Late blight"),
      ("Potato___healthy", "Healthy"),
    ],
    "Raspberry": [("Raspberry___healthy", "Healthy")],
    "Soybean": [("Soybean___healthy", "Healthy")],
    "Squash": [("Squash___Powdery_mildew", "Powdery mildew")],
    "Strawberry": [
      ("Strawberry___Leaf_scorch", "Leaf scorch"),
      ("Strawberry___healthy", "Healthy"),
    ],
    "Tomato": [
      ("Tomato___Bacterial_spot", "Bacterial spot"),
      ("Tomato___Early_blight", "Early blight"),
      ("Tomato___Late_blight", "Late blight"),
      ("Tomato___Leaf_Mold", "Leaf Mold"),
      ("Tomato___Septoria_leaf_spot", "Septoria leaf spot"),
      ("Tomato___Spider_mites Two-spotted_spider_mite", "Spider mites (Two-spotted spider mite)"),
      ("Tomato___Target_Spot", "Target Spot"),
      ("Tomato___Tomato_Yellow_Leaf_Curl_Virus", "Tomato Yellow Leaf Curl Virus"),
      ("Tomato___Tomato_mosaic_virus", "Tomato mosaic virus"),
      ("Tomato___healthy", "Healthy"),
    ],
  };

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final text = await rootBundle.loadString("assets/disease_management.json");
      if (mounted) {
        setState(() => _management = jsonDecode(text) as Map<String, dynamic>);
      }
    } catch (_) {
      // Guide still lists diseases without the detail sheet data.
    }
  }

  void _showDetail(String crop, String labelId, String diseaseDisplay) {
    final entry = _management?[labelId] as Map<String, dynamic>?;
    final mgmt = (entry?["management"] as List?)?.map((e) => e.toString()).toList() ?? const <String>[];
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("$crop — $diseaseDisplay",
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            const Text("Management advice (bundled knowledge base)",
                style: TextStyle(fontSize: 13, color: Colors.black54)),
            const SizedBox(height: 14),
            if (mgmt.isEmpty)
              const Text("No management notes bundled for this disease yet.")
            else
              for (var i = 0; i < mgmt.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        radius: 12,
                        backgroundColor: const Color(0xFF2E7D32),
                        child: Text("${i + 1}",
                            style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                      ),
                      const SizedBox(width: 10),
                      Expanded(child: Text(mgmt[i], style: const TextStyle(fontSize: 15))),
                    ],
                  ),
                ),
            const SizedBox(height: 8),
            const Text(
              "Medicines: use active-ingredient names only; follow the product "
              "label for dose/interval and wear protective gear.",
              style: TextStyle(fontSize: 12, color: Colors.black54),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(sheetCtx);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => CameraScreen(initialCrop: crop),
                    ),
                  );
                },
                icon: const Icon(Icons.camera_alt),
                label: Text("Scan this crop ($crop)"),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Crop Guide")),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          for (final entry in _guide.entries) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
              child: Text(
                entry.key,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
            ),
            for (final (labelId, disease) in entry.value)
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
                        : "Tap for treatment advice.",
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _showDetail(entry.key, labelId, disease),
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
