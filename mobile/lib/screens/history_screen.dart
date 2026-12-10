import "package:flutter/material.dart";

import "../models/scan_result.dart";
import "../services/history_service.dart";
import "../widgets/history_tile.dart";
import "camera_screen.dart";
import "result_screen.dart";

/// Local scan history backed by SQLite (sqflite). Tap an entry to reopen it.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final HistoryService _history = HistoryService();
  late Future<List<ScanResult>> _future;

  @override
  void initState() {
    super.initState();
    _future = _history.getAll();
  }

  Future<void> _refresh() async {
    setState(() => _future = _history.getAll());
    await _future;
  }

  Future<void> _delete(ScanResult result) async {
    await _history.delete(result.scanId);
    await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("My History")),
      body: FutureBuilder<List<ScanResult>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Text(
                  "Could not load history.\n${snapshot.error}",
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          final items = snapshot.data ?? const <ScanResult>[];
          if (items.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.history, size: 72, color: Color(0xFFA5D6A7)),
                    const SizedBox(height: 16),
                    const Text(
                      "No scans yet",
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      "Scan your first leaf and the result will be saved here — "
                      "even without internet.",
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14, color: Colors.black54),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton.icon(
                      onPressed: () => Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(builder: (_) => const CameraScreen()),
                      ),
                      icon: const Icon(Icons.camera_alt),
                      label: const Text("Scan Plant"),
                    ),
                  ],
                ),
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView.builder(
              itemCount: items.length,
              itemBuilder: (context, index) {
                final result = items[index];
                return HistoryTile(
                  result: result,
                  onDelete: () => _delete(result),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => ResultScreen(result: result)),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
