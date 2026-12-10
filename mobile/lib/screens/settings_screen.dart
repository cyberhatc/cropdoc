import "dart:convert";

import "package:flutter/material.dart";
import "package:http/http.dart" as http;

import "../services/detection_service.dart";

/// Settings: language (stored locally for now — full localisation in progress),
/// accessibility, model info and the mandatory disclaimer.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String _language = "English";
  bool _largeText = false;
  bool _shareForImprovement = false;
  bool _checkingUpdate = false;

  Future<void> _checkForUpdate() async {
    setState(() => _checkingUpdate = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final res = await http
          .get(Uri.parse("http://10.0.2.2:8000/api/v1/model/latest"))
          .timeout(const Duration(seconds: 5));
      if (res.statusCode == 200) {
        final body = jsonDecode(res.body) as Map<String, dynamic>;
        final latest = body["version"]?.toString() ?? "unknown";
        messenger.showSnackBar(SnackBar(
          content: Text(latest == DetectionService.modelVersion
              ? "You're up to date (${DetectionService.modelVersion})"
              : "Newer model available: $latest (yours: ${DetectionService.modelVersion})"),
        ));
      } else {
        messenger.showSnackBar(const SnackBar(content: Text("Could not check for updates right now.")));
      }
    } catch (_) {
      messenger.showSnackBar(const SnackBar(content: Text("Offline — update check failed. Your bundled model still works.")));
    } finally {
      if (mounted) setState(() => _checkingUpdate = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Settings")),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text("Language",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Card(
            child: RadioGroup<String>(
              groupValue: _language,
              onChanged: (v) => setState(() => _language = v ?? _language),
              child: Column(
                children: [
                  for (final lang in const ["English", "हिन्दी (Hindi)", "ಕನ್ನಡ (Kannada)"])
                    RadioListTile<String>(
                      title: Text(lang),
                      value: lang,
                      activeColor: const Color(0xFF2E7D32),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Text("Accessibility & privacy",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  secondary: const Icon(Icons.format_size),
                  title: const Text("Large text"),
                  subtitle: const Text("Easier to read in sunlight"),
                  value: _largeText,
                  activeThumbColor: const Color(0xFF2E7D32),
                  onChanged: (v) => setState(() => _largeText = v),
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.cloud_upload_outlined),
                  title: const Text("Share scans to improve the model"),
                  subtitle: const Text("Off = everything stays on this phone"),
                  value: _shareForImprovement,
                  activeThumbColor: const Color(0xFF2E7D32),
                  onChanged: (v) => setState(() => _shareForImprovement = v),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Text("About",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                const ListTile(
                  leading: Icon(Icons.smart_toy_outlined),
                  title: Text("Model"),
                  subtitle: Text(DetectionService.modelVersion),
                ),
                const ListTile(
                  leading: Icon(Icons.eco_outlined),
                  title: Text("Supported crops"),
                  subtitle: Text("14 crops · 38 diseases (Apple → Tomato)"),
                ),
                const ListTile(
                  leading: Icon(Icons.info_outline),
                  title: Text("Version"),
                  subtitle: Text("CropDoc 0.1.0"),
                ),
                ListTile(
                  leading: const Icon(Icons.system_update),
                  title: const Text("Model update"),
                  subtitle: const Text("Check the server for a newer model"),
                  trailing: _checkingUpdate
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : TextButton(
                          onPressed: _checkForUpdate,
                          child: const Text("Check now"),
                        ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF8E1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFFFE082)),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.warning_amber, color: Color(0xFFE65100)),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    "Disclaimer: This is an AI-assisted suggestion, not a guaranteed "
                    "diagnosis. For serious cases consult a local agriculture expert. "
                    "Always follow pesticide product labels and local regulations.",
                    style: TextStyle(fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
