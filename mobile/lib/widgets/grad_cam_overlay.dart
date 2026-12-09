import "dart:typed_data";

import "package:flutter/widgets.dart";

/// Grad-CAM heatmap overlay (Phase 7): composes a heatmap image over the
/// diagnosed leaf image to show *where* the model looked.
class GradCamOverlay extends StatelessWidget {
  final Uint8List? heatmapBytes;
  final Widget child;
  final double opacity;

  const GradCamOverlay({
    super.key,
    required this.child,
    this.heatmapBytes,
    this.opacity = 0.5,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.passthrough,
      children: [
        child,
        if (heatmapBytes != null)
          Positioned.fill(
            child: Opacity(
              opacity: opacity,
              child: Image.memory(
                heatmapBytes!,
                fit: BoxFit.cover,
              ),
            ),
          ),
      ],
    );
  }
}
