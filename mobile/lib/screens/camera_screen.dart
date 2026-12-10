import "dart:typed_data";

import "package:flutter/material.dart";
import "package:image_picker/image_picker.dart";

import "../models/scan_result.dart";
import "../services/detection_service.dart";
import "result_screen.dart";

/// Camera / capture screen: capture a photo (camera or gallery) -> scan -> result.
/// Phase 6 wires capture -> DetectionService.scan -> ResultScreen.
class CameraScreen extends StatefulWidget {
  /// When true (opened from "Upload from Gallery"), open the gallery right away.
  final bool startWithGallery;

  const CameraScreen({super.key, this.startWithGallery = false});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  final DetectionService _detection = DetectionService();
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.startWithGallery) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _pickFromGallery());
    }
  }

  Future<void> _scanBytes(Uint8List bytes) async {
    final ScanResult result = await _detection.scan(imageBytes: bytes);
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => ResultScreen(result: result, imageBytes: bytes),
      ),
    );
  }

  Future<void> _captureAndScan() async {
    setState(() => _busy = true);
    try {
      final picker = ImagePicker();
      final XFile? file = await picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1024,
      );
      if (file == null) {
        if (mounted) setState(() => _busy = false);
        return;
      }
      await _scanBytes(await file.readAsBytes());
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = "Could not capture image: $e";
      });
    }
  }

  Future<void> _pickFromGallery() async {
    setState(() => _busy = true);
    try {
      final picker = ImagePicker();
      final XFile? file = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
      );
      if (file == null) {
        if (mounted) setState(() => _busy = false);
        return;
      }
      await _scanBytes(await file.readAsBytes());
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = "Could not pick image: $e";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Scan Plant")),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const SizedBox(height: 12),
          Center(
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(color: Color(0xFFE3F2E1), shape: BoxShape.circle),
              child: const Icon(Icons.camera_alt, size: 56, color: Color(0xFF2E7D32)),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            "Take a clear photo of one affected leaf",
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            "Fill the frame with a single leaf so the model can spot the disease.",
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: Colors.black54),
          ),
          const SizedBox(height: 20),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Photo tips",
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  for (final tip in const [
                    (Icons.center_focus_strong, "One leaf fills most of the frame"),
                    (Icons.wb_sunny, "Daylight — avoid flash and shadows"),
                    (Icons.straighten, "Hold the phone 15–20 cm from the leaf"),
                    (Icons.blur_off, "Tap to focus; avoid blurry photos"),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        children: [
                          Icon(tip.$1, size: 20, color: const Color(0xFF2E7D32)),
                          const SizedBox(width: 10),
                          Expanded(child: Text(tip.$2, style: const TextStyle(fontSize: 14))),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 56,
            child: ElevatedButton.icon(
              onPressed: _busy ? null : _captureAndScan,
              icon: const Icon(Icons.camera),
              label: Text(_busy ? "Opening camera..." : "Take Photo"),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 52,
            child: OutlinedButton.icon(
              onPressed: _busy ? null : _pickFromGallery,
              icon: const Icon(Icons.photo_library),
              label: const Text("Choose from Gallery"),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFEBEE),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(_error!, textAlign: TextAlign.center),
            ),
          ],
        ],
      ),
    );
  }
}
