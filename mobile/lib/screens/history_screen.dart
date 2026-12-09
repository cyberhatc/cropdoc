import "package:flutter/material.dart";

import "../models/scan_result.dart";
import "../services/history_service.dart";
import "../widgets/history_tile.dart";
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
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24.0),
                child: Text(
                  "No scans yet.\nTap \"Scan Plant\" on the home screen to scan your first leaf.",
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16),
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
