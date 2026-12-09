import "package:path/path.dart";
import "package:sqflite/sqflite.dart";
import "package:path_provider/path_provider.dart";

import "../models/scan_result.dart";

/// Local scan history (SQLite via sqflite; Phase 6).
class HistoryService {
  Database? _db;

  Future<Database> _init() async {
    final dir = await getDatabasesPath();
    _db = await openDatabase(
      join(dir, "cropdoc_history.db"),
      version: 1,
      onCreate: (db, version) async {
        await db.execute(
          "CREATE TABLE scans ("
          "id INTEGER PRIMARY KEY AUTOINCREMENT, "
          "scan_id TEXT, "
          "unsure INTEGER, "
          "top_label TEXT, "
          "confidence REAL, "
          "model_version TEXT, "
          "advice_summary TEXT, "
          "created_at INTEGER)",
        );
      },
    );
    return _db!;
  }

  Future<List<ScanResult>> getAll() async {
    final db = await _init();
    final rows = await db.query(
      "scans",
      orderBy: "created_at DESC",
    );
    return rows.map((r) => ScanResult(
      scanId: r["scan_id"]?.toString() ?? "",
      unsure: r["unsure"] == 1,
      predictions: [
        Prediction(
          label: r["top_label"]?.toString() ?? "Unknown",
          confidence: (r["confidence"] as num?)?.toDouble() ?? 0.0,
        ),
      ],
      modelVersion: r["model_version"]?.toString() ?? "unknown",
      timestamp: DateTime.fromMillisecondsSinceEpoch(
        (r["created_at"] as int?) ?? 0,
      ),
    )).toList();
  }

  Future<void> save(ScanResult result) async {
    final db = await _init();
    await db.insert(
      "scans",
      {
        "scan_id": result.scanId,
        "unsure": result.unsure ? 1 : 0,
        "top_label": result.predictions.first.label,
        "confidence": result.predictions.first.confidence,
        "model_version": result.modelVersion,
        "advice_summary": null,
        "created_at": result.timestamp.millisecondsSinceEpoch,
      },
    );
  }

  Future<void> delete(String scanId) async {
    final db = await _init();
    await db.delete(
      "scans",
      where: "scan_id = ?",
      whereArgs: [scanId],
    );
  }
}
