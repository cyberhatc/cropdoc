import "package:flutter/material.dart";

import "../models/scan_result.dart";
import "../services/history_service.dart";
import "../widgets/history_tile.dart";
import "camera_screen.dart";
import "result_screen.dart";

/// Local scan history backed by SQLite (sqflite), with search + crop filter.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final HistoryService _history = HistoryService();
  late Future<List<ScanResult>> _future;
  String _query = "";
  String _cropFilter = "All";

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

  static String _cropOf(ScanResult r) {
    if (r.predictions.isEmpty) return "Unknown";
    final label = r.predictions.first.label;
    final crop = label.contains("___") ? label.split("___").first : label;
    return crop.replaceAll("_", " ").replaceAll(",", "");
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

          final crops = <String>{"All", ...items.map(_cropOf)};
          final filtered = items.where((r) {
            final label = r.predictions.isNotEmpty ? r.predictions.first.label : "";
            final matchesQuery = _query.isEmpty ||
                label.toLowerCase().replaceAll("_", " ").contains(_query.toLowerCase());
            final matchesCrop = _cropFilter == "All" || _cropOf(r) == _cropFilter;
            return matchesQuery && matchesCrop;
          }).toList();

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: TextField(
                  decoration: InputDecoration(
                    hintText: "Search disease or crop…",
                    prefixIcon: const Icon(Icons.search),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  onChanged: (v) => setState(() => _query = v),
                ),
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    for (final crop in crops)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(crop),
                          selected: _cropFilter == crop,
                          onSelected: (_) => setState(() => _cropFilter = crop),
                          selectedColor: const Color(0xFF2E7D32),
                          labelStyle: TextStyle(
                            color: _cropFilter == crop ? Colors.white : Colors.black87,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: filtered.isEmpty
                    ? const Center(child: Text("No scans match your search."))
                    : RefreshIndicator(
                        onRefresh: _refresh,
                        child: ListView.builder(
                          padding: const EdgeInsets.only(top: 8, bottom: 16),
                          itemCount: filtered.length,
                          itemBuilder: (context, index) {
                            final result = filtered[index];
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
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
