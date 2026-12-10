import "package:path/path.dart";
import "package:sqflite/sqflite.dart";

import "../models/scan_result.dart";

/// Local scan history (SQLite via sqflite; Phase 6).
class HistoryService {
  Database? _db;

  Future<Database> _init() async {
    final dir = await getDatabasesPath();
    _db = await openDatabase(
      join(dir, "cropdoc_history.db"),
      version: 2,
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
        await _createPlanTable(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) await _createPlanTable(db);
      },
    );
    return _db!;
  }

  Future<void> _createPlanTable(Database db) async {
    await db.execute(
      "CREATE TABLE IF NOT EXISTS plan_tasks ("
      "id INTEGER PRIMARY KEY AUTOINCREMENT, "
      "scan_id TEXT, "
      "step_index INTEGER, "
      "step_text TEXT, "
      "done INTEGER)",
    );
  }

  /// Saves a recovery plan for a scan once (existing progress is kept).
  Future<void> savePlan(String scanId, List<String> steps) async {
    final db = await _init();
    final existing = await db.query(
      "plan_tasks",
      where: "scan_id = ?",
      whereArgs: [scanId],
      limit: 1,
    );
    if (existing.isNotEmpty) return;
    final batch = db.batch();
    for (var i = 0; i < steps.length; i++) {
      batch.insert("plan_tasks", {
        "scan_id": scanId,
        "step_index": i,
        "step_text": steps[i],
        "done": 0,
      });
    }
    await batch.commit(noResult: true);
  }

  Future<({List<String> steps, Set<int> done})?> getPlan(String scanId) async {
    final db = await _init();
    final rows = await db.query(
      "plan_tasks",
      where: "scan_id = ?",
      whereArgs: [scanId],
      orderBy: "step_index ASC",
    );
    if (rows.isEmpty) return null;
    return (
      steps: rows.map((r) => r["step_text"]?.toString() ?? "").toList(),
      done: {
        for (final r in rows)
          if (r["done"] == 1) (r["step_index"] as int? ?? 0),
      },
    );
  }

  Future<void> setStepDone(String scanId, int index, bool done) async {
    final db = await _init();
    await db.update(
      "plan_tasks",
      {"done": done ? 1 : 0},
      where: "scan_id = ? AND step_index = ?",
      whereArgs: [scanId, index],
    );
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
