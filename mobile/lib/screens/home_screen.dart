import "package:flutter/material.dart";

import "camera_screen.dart";
import "crop_guide_screen.dart";
import "history_screen.dart";
import "settings_screen.dart";

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _open(BuildContext context, Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  static const List<String> _crops = [
    "Apple", "Blueberry", "Cherry", "Corn", "Grape", "Orange", "Peach",
    "Pepper Bell", "Potato", "Raspberry", "Soybean", "Squash",
    "Strawberry", "Tomato",
  ];

  Widget _quickTile(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String sub,
    required VoidCallback onTap,
  }) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: const Color(0xFFE3F2E1),
                child: Icon(icon, color: const Color(0xFF2E7D32), size: 22),
              ),
              const SizedBox(height: 12),
              Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
              const SizedBox(height: 2),
              Text(sub, style: const TextStyle(fontSize: 12, color: Colors.black54)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _step(int n, String title, String sub) {
    return Expanded(
      child: Column(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: const Color(0xFF2E7D32),
            child: Text("$n", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(height: 8),
          Text(title, textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
          const SizedBox(height: 2),
          Text(sub, textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11, color: Colors.black54)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.fromLTRB(20, 48, 20, 24),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF2E7D32), Color(0xFF43A047)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
            ),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 26,
                  backgroundColor: Colors.white24,
                  child: Icon(Icons.eco, color: Colors.white, size: 28),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("CropDoc",
                          style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.white)),
                      Text("Plant disease detector",
                          style: TextStyle(fontSize: 14, color: Colors.white70)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.circle, size: 8, color: Color(0xFFA5D6A7)),
                      SizedBox(width: 6),
                      Text("Offline ready", style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("Scan your plant",
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                const Text("Take a photo of a sick leaf — get the disease, confidence and a treatment plan in seconds.",
                    style: TextStyle(fontSize: 15, color: Colors.black54)),
                const SizedBox(height: 20),

                // Hero scan card
                Material(
                  borderRadius: BorderRadius.circular(20),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () => _open(context, const CameraScreen()),
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF2E7D32), Color(0xFF388E3C)],
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                        ),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: const BoxDecoration(color: Colors.white24, shape: BoxShape.circle),
                            child: const Icon(Icons.camera_alt, color: Colors.white, size: 30),
                          ),
                          const SizedBox(width: 16),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text("Scan Plant",
                                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white)),
                                SizedBox(height: 2),
                                Text("Camera — works even without internet",
                                    style: TextStyle(fontSize: 13, color: Colors.white70)),
                              ],
                            ),
                          ),
                          const Icon(Icons.arrow_forward_ios, color: Colors.white70, size: 18),
                        ],
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // Quick actions grid
                Row(
                  children: [
                    Expanded(
                      child: _quickTile(context,
                          icon: Icons.photo_library,
                          label: "Upload from Gallery",
                          sub: "Pick a leaf photo",
                          onTap: () => _open(context, const CameraScreen(startWithGallery: true))),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _quickTile(context,
                          icon: Icons.history,
                          label: "My History",
                          sub: "Past scans",
                          onTap: () => _open(context, const HistoryScreen())),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _quickTile(context,
                          icon: Icons.menu_book,
                          label: "Crop Guide",
                          sub: "All 14 crops",
                          onTap: () => _open(context, const CropGuideScreen())),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _quickTile(context,
                          icon: Icons.settings,
                          label: "Settings",
                          sub: "Language & more",
                          onTap: () => _open(context, const SettingsScreen())),
                    ),
                  ],
                ),

                const SizedBox(height: 28),
                const Text("How it works",
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
                    child: Row(
                      children: [
                        _step(1, "Take photo", "One leaf, good light"),
                        _step(2, "AI diagnosis", "Disease + confidence"),
                        _step(3, "Treatment", "Organic-first plan"),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 24),
                const Text("Supported crops",
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final crop in _crops)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: Chip(
                            avatar: const Icon(Icons.eco, size: 16, color: Color(0xFF2E7D32)),
                            label: Text(crop),
                            backgroundColor: Colors.white,
                            side: const BorderSide(color: Color(0xFFC8E6C9)),
                          ),
                        ),
                    ],
                  ),
                ),

                const SizedBox(height: 28),
                const Text(
                  "This is an AI-assisted suggestion, not a guaranteed diagnosis. "
                  "For serious cases consult a local agriculture expert.",
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: Colors.black54),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
