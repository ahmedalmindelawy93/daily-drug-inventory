import 'dart:math' as math;

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/models.dart';
import '../utils/formatting.dart';

/// Thrown when a drug with the same name already exists.
class DuplicateDrugException implements Exception {
  const DuplicateDrugException(this.name);

  final String name;

  @override
  String toString() => 'DuplicateDrugException: $name';
}

/// SQLite-backed storage for drugs and their stock history.
///
/// Every quantity change is recorded in `stock_logs`, which is what the daily
/// report is built from.
class InventoryRepository {
  InventoryRepository({this.databasePath});

  /// Shared instance used by the app.
  static final InventoryRepository instance = InventoryRepository();

  /// Optional explicit database path (defaults to the app databases folder).
  final String? databasePath;

  Future<Database>? _opening;

  Future<Database> _database() async {
    try {
      return await (_opening ??= _open());
    } catch (_) {
      _opening = null;
      rethrow;
    }
  }

  Future<Database> _open() async {
    final String path =
        databasePath ?? p.join(await getDatabasesPath(), 'drug_inventory.db');
    return openDatabase(path, version: 1, onCreate: _onCreate);
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE drugs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        unit TEXT NOT NULL,
        quantity INTEGER NOT NULL DEFAULT 0,
        min_quantity INTEGER NOT NULL DEFAULT 0,
        updated_at INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE stock_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        drug_id INTEGER NOT NULL,
        delta INTEGER NOT NULL,
        quantity_after INTEGER NOT NULL,
        day TEXT NOT NULL,
        created_at INTEGER NOT NULL
      )
    ''');
    await db.execute('CREATE INDEX idx_stock_logs_day ON stock_logs(day)');
    await db.execute(
      'CREATE INDEX idx_stock_logs_drug ON stock_logs(drug_id, day)',
    );
  }

  /// Closes the underlying database (used by tests).
  Future<void> close() async {
    final Future<Database>? opening = _opening;
    _opening = null;
    if (opening != null) {
      final Database db = await opening;
      await db.close();
    }
  }

  Future<List<Drug>> getDrugs() async {
    final Database db = await _database();
    final List<Map<String, Object?>> rows = await db.query(
      'drugs',
      orderBy: 'name COLLATE NOCASE ASC',
    );
    return rows.map(Drug.fromMap).toList();
  }

  Future<int> addDrug({
    required String name,
    required String unit,
    required int quantity,
    required int minQuantity,
  }) async {
    final String cleanName = name.trim();
    final int startQuantity = math.max(0, quantity);
    final Database db = await _database();
    return db.transaction<int>((Transaction txn) async {
      final List<Map<String, Object?>> duplicates = await txn.query(
        'drugs',
        columns: <String>['id'],
        where: 'name = ? COLLATE NOCASE',
        whereArgs: <Object?>[cleanName],
        limit: 1,
      );
      if (duplicates.isNotEmpty) {
        throw DuplicateDrugException(cleanName);
      }
      final DateTime now = DateTime.now();
      final int id = await txn.insert('drugs', <String, Object?>{
        'name': cleanName,
        'unit': unit.trim(),
        'quantity': startQuantity,
        'min_quantity': math.max(0, minQuantity),
        'updated_at': now.millisecondsSinceEpoch,
      });
      await txn.insert('stock_logs', <String, Object?>{
        'drug_id': id,
        'delta': startQuantity,
        'quantity_after': startQuantity,
        'day': dayKey(now),
        'created_at': now.millisecondsSinceEpoch,
      });
      return id;
    });
  }

  Future<void> updateDrugDetails({
    required int id,
    required String name,
    required String unit,
    required int minQuantity,
  }) async {
    final String cleanName = name.trim();
    final Database db = await _database();
    await db.transaction<void>((Transaction txn) async {
      final List<Map<String, Object?>> duplicates = await txn.query(
        'drugs',
        columns: <String>['id'],
        where: 'name = ? COLLATE NOCASE AND id != ?',
        whereArgs: <Object?>[cleanName, id],
        limit: 1,
      );
      if (duplicates.isNotEmpty) {
        throw DuplicateDrugException(cleanName);
      }
      await txn.update(
        'drugs',
        <String, Object?>{
          'name': cleanName,
          'unit': unit.trim(),
          'min_quantity': math.max(0, minQuantity),
          'updated_at': DateTime.now().millisecondsSinceEpoch,
        },
        where: 'id = ?',
        whereArgs: <Object?>[id],
      );
    });
  }

  /// Sets the stock to an exact value (never below zero).
  Future<void> setQuantity(int id, int newQuantity) {
    return _changeQuantity(id, (int current) => newQuantity);
  }

  /// Adds [delta] (may be negative) to the stock, never going below zero.
  Future<void> adjustQuantity(int id, int delta) {
    return _changeQuantity(id, (int current) => current + delta);
  }

  Future<void> _changeQuantity(
    int id,
    int Function(int current) compute,
  ) async {
    final Database db = await _database();
    await db.transaction<void>((Transaction txn) async {
      final List<Map<String, Object?>> rows = await txn.query(
        'drugs',
        columns: <String>['quantity'],
        where: 'id = ?',
        whereArgs: <Object?>[id],
        limit: 1,
      );
      if (rows.isEmpty) {
        throw StateError('Drug $id does not exist');
      }
      final int current = rows.first['quantity']! as int;
      final int updated = math.max(0, compute(current));
      if (updated == current) {
        return;
      }
      final DateTime now = DateTime.now();
      await txn.update(
        'drugs',
        <String, Object?>{
          'quantity': updated,
          'updated_at': now.millisecondsSinceEpoch,
        },
        where: 'id = ?',
        whereArgs: <Object?>[id],
      );
      await txn.insert('stock_logs', <String, Object?>{
        'drug_id': id,
        'delta': updated - current,
        'quantity_after': updated,
        'day': dayKey(now),
        'created_at': now.millisecondsSinceEpoch,
      });
    });
  }

  /// Deletes a drug together with its stock history.
  Future<void> deleteDrug(int id) async {
    final Database db = await _database();
    await db.transaction<void>((Transaction txn) async {
      await txn.delete(
        'stock_logs',
        where: 'drug_id = ?',
        whereArgs: <Object?>[id],
      );
      await txn.delete('drugs', where: 'id = ?', whereArgs: <Object?>[id]);
    });
  }

  /// Closing stock and net change per drug for [day]. Drugs that did not
  /// exist yet on that day are left out.
  Future<List<ReportRow>> getReportRows(DateTime day) async {
    final Database db = await _database();
    final String key = dayKey(day);
    final List<Map<String, Object?>> rows = await db.rawQuery('''
      SELECT
        d.id AS id,
        d.name AS name,
        d.unit AS unit,
        d.min_quantity AS min_quantity,
        COALESCE((
          SELECT l.quantity_after FROM stock_logs l
          WHERE l.drug_id = d.id AND l.day <= ?
          ORDER BY l.id DESC LIMIT 1
        ), -1) AS closing_quantity,
        COALESCE((
          SELECT SUM(l.delta) FROM stock_logs l
          WHERE l.drug_id = d.id AND l.day = ?
        ), 0) AS day_change
      FROM drugs d
      ORDER BY d.name COLLATE NOCASE ASC
    ''', <Object?>[key, key]);
    return rows
        .map(ReportRow.fromMap)
        .where((ReportRow row) => row.closingQuantity >= 0)
        .toList();
  }

  /// Individual stock changes recorded on [day], oldest first.
  Future<List<StockMovement>> getMovements(DateTime day) async {
    final Database db = await _database();
    final List<Map<String, Object?>> rows = await db.rawQuery(
      '''
      SELECT
        d.name AS name,
        d.unit AS unit,
        l.delta AS delta,
        l.quantity_after AS quantity_after,
        l.created_at AS created_at
      FROM stock_logs l
      JOIN drugs d ON d.id = l.drug_id
      WHERE l.day = ? AND l.delta != 0
      ORDER BY l.id ASC
    ''',
      <Object?>[dayKey(day)],
    );
    return rows.map(StockMovement.fromMap).toList();
  }
}
