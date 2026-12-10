import "dart:typed_data";

import "package:camera/camera.dart";
import "package:flutter/material.dart";
import "package:image/image.dart" as img;
import "package:image_picker/image_picker.dart";

import "../models/scan_result.dart";
import "../services/detection_service.dart";
import "result_screen.dart";

/// Scan screen: live camera viewfinder (guide overlay, flip camera, crop
/// selector) with gallery fallback, photo-quality check (blur/darkness),
/// then on-device detection -> result.
class CameraScreen extends StatefulWidget {
  /// When true (opened from "Upload from Gallery"), open the gallery right away.
  final bool startWithGallery;

  /// Pre-selected crop (from Crop Guide "Scan this crop").
  final String? initialCrop;

  const CameraScreen({super.key, this.startWithGallery = false, this.initialCrop});

  static const List<String> cropOptions = [
    "Auto", "Apple", "Blueberry", "Cherry (including sour)", "Corn (maize)",
    "Grape", "Orange", "Peach", "Pepper Bell", "Potato", "Raspberry",
    "Soybean", "Squash", "Strawberry", "Tomato",
  ];

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  final DetectionService _detection = DetectionService();
  CameraController? _controller;
  List<CameraDescription> _cameras = const [];
  int _camIndex = 0;
  bool _cameraReady = false;
  bool _cameraFailed = false;
  bool _busy = false;
  String? _error;
  String _crop = "Auto";

  @override
  void initState() {
    super.initState();
    _crop = widget.initialCrop ?? "Auto";
    if (widget.startWithGallery) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _pickFromGallery());
    } else {
      _initCamera();
    }
  }

  Future<void> _initCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) throw StateError("no cameras");
      // Prefer back camera.
      _camIndex = _cameras.indexWhere((c) => c.lensDirection == CameraLensDirection.back);
      if (_camIndex < 0) _camIndex = 0;
      await _startController(_camIndex);
    } catch (_) {
      if (mounted) setState(() => _cameraFailed = true);
    }
  }

  Future<void> _startController(int index) async {
    final old = _controller;
    final controller = CameraController(
      _cameras[index],
      ResolutionPreset.medium,
      enableAudio: false,
    );
    _controller = controller;
    await controller.initialize();
    await old?.dispose();
    if (!mounted) return;
    setState(() {
      _cameraReady = true;
      _cameraFailed = false;
      _camIndex = index;
    });
  }

  Future<void> _flipCamera() async {
    if (_cameras.length < 2 || _busy) return;
    final next = (_camIndex + 1) % _cameras.length;
    setState(() => _cameraReady = false);
    try {
      await _startController(next);
    } catch (_) {
      if (mounted) setState(() => _cameraFailed = true);
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  /// Photo quality: Laplacian variance (sharpness) + mean brightness on a
  /// 128px grayscale copy. Heuristic, conservative — user can scan anyway.
  ({bool blurry, bool dark}) _quality(Uint8List bytes) {
    try {
      final decoded = img.decodeImage(bytes);
      if (decoded == null) return (blurry: false, dark: false);
      final small = img.grayscale(
        img.copyResize(decoded, width: 128, height: 128, interpolation: img.Interpolation.linear),
      );
      var sum = 0.0;
      final laps = <double>[];
      for (var y = 1; y < 127; y++) {
        for (var x = 1; x < 127; x++) {
          final c = small.getPixel(x, y).r.toDouble();
          sum += c;
          final lap = -4 * c +
              small.getPixel(x - 1, y).r +
              small.getPixel(x + 1, y).r +
              small.getPixel(x, y - 1).r +
              small.getPixel(x, y + 1).r;
          laps.add(lap.toDouble());
        }
      }
      final mean = sum / (126 * 126);
      final lapMean = laps.reduce((a, b) => a + b) / laps.length;
      final lapVar = laps.map((v) => (v - lapMean) * (v - lapMean)).reduce((a, b) => a + b) / laps.length;
      return (blurry: lapVar < 60, dark: mean < 40);
    } catch (_) {
      return (blurry: false, dark: false);
    }
  }

  Future<bool> _confirmQuality(Uint8List bytes) async {
    final q = _quality(bytes);
    if (!q.blurry && !q.dark) return true;
    final issues = [
      if (q.blurry) "The photo looks blurry.",
      if (q.dark) "The photo looks too dark.",
    ].join(" ");
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Photo quality"),
        content: Text("$issues Retake in daylight with the leaf filling the frame, or scan anyway (result may be wrong)."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("Retake")),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text("Scan anyway")),
        ],
      ),
    );
    return ok ?? false;
  }

  Future<void> _scanBytes(Uint8List bytes) async {
    if (!await _confirmQuality(bytes)) {
      if (mounted) setState(() => _busy = false);
      return;
    }
    final ScanResult result = await _detection.scan(
      imageBytes: bytes,
      cropHint: _crop == "Auto" ? null : _crop,
    );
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
      final XFile? file = await picker.pickImage(source: ImageSource.camera, maxWidth: 1024);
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

  Future<void> _captureLive() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    setState(() => _busy = true);
    try {
      final shot = await controller.takePicture();
      await _scanBytes(await shot.readAsBytes());
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = "Could not take photo: $e";
      });
    }
  }

  Future<void> _pickFromGallery() async {
    setState(() => _busy = true);
    try {
      final picker = ImagePicker();
      final XFile? file = await picker.pickImage(source: ImageSource.gallery, maxWidth: 1024);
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

  Widget _cropSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("Which plant is this? (optional)",
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final crop in CameraScreen.cropOptions)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(crop == "Auto" ? "Auto-detect plant" : crop),
                    selected: _crop == crop,
                    onSelected: (_) => setState(() => _crop = crop),
                    selectedColor: const Color(0xFF2E7D32),
                    labelStyle: TextStyle(
                      color: _crop == crop ? Colors.white : Colors.black87,
                      fontWeight: FontWeight.w600,
                    ),
                    avatar: crop == "Auto"
                        ? const Icon(Icons.auto_awesome, size: 16)
                        : const Icon(Icons.eco, size: 16),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _tipsCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Photo tips", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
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
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_cameraReady && !_cameraFailed && _controller != null) {
      return Scaffold(
        appBar: AppBar(title: const Text("Scan Plant")),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  AspectRatio(
                    aspectRatio: _controller!.value.aspectRatio,
                    child: CameraPreview(_controller!),
                  ),
                  Container(
                    width: 220,
                    height: 220,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white70, width: 3),
                    ),
                    child: const Center(
                      child: Icon(Icons.center_focus_strong, color: Colors.white70, size: 36),
                    ),
                  ),
                  Positioned(
                    bottom: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(20)),
                      child: const Text("Align one leaf inside the circle",
                          style: TextStyle(color: Colors.white, fontSize: 12)),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _cropSelector(),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                IconButton.filledTonal(
                  onPressed: _busy ? null : _pickFromGallery,
                  icon: const Icon(Icons.photo_library),
                  tooltip: "Choose from Gallery",
                ),
                FilledButton(
                  onPressed: _busy ? null : _captureLive,
                  style: FilledButton.styleFrom(
                    shape: const CircleBorder(),
                    padding: const EdgeInsets.all(24),
                    backgroundColor: const Color(0xFF2E7D32),
                  ),
                  child: const Icon(Icons.camera, size: 32, color: Colors.white),
                ),
                IconButton.filledTonal(
                  onPressed: (_cameras.length < 2 || _busy) ? null : _flipCamera,
                  icon: const Icon(Icons.cameraswitch),
                  tooltip: "Flip camera",
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text("Take Photo", textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Colors.black54)),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(_error!, textAlign: TextAlign.center),
              ),
          ],
        ),
      );
    }

    // Fallback (no live camera / tests): picker-based capture.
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
          _cropSelector(),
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
          _tipsCard(),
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
