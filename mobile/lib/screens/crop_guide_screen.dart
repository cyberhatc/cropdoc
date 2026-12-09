import "package:flutter/material.dart";

class CropGuideScreen extends StatelessWidget {
  const CropGuideScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Crop Guide")),
      body: const Center(
        child: Text("Disease library per crop (offline) — Phase 6"),
      ),
    );
  }
}
