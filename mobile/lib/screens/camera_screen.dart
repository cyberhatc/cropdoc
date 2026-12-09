import "package:flutter/material.dart";

class CameraScreen extends StatelessWidget {
  const CameraScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Scan Plant")),
      body: const Center(
        child: Text("Camera viewfinder with leaf guide — Phase 6"),
      ),
    );
  }
}
