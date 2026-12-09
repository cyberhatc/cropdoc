import "package:flutter/material.dart";

import "camera_screen.dart";

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _startScan(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CameraScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("CropDoc")),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.eco, size: 96, color: Color(0xFF2E7D32)),
            const SizedBox(height: 16),
            const Text(
              "Scan your plant to detect disease",
              style: TextStyle(fontSize: 20),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => _startScan(context),
              icon: const Icon(Icons.camera),
              label: const Text("Scan Plant"),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                textStyle: const TextStyle(fontSize: 18),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
