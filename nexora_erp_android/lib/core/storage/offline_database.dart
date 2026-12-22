import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class QueuedOperation {
  const QueuedOperation({
    required this.id,
    required this.opKey,
    required this.payload,
    required this.createdAt,
    required this.retries,
    this.lastError,
  });

  final int id;
  final String opKey;
  final dynamic payload;
  final int createdAt;
  final int retries;
  final String? lastError;
}

class OfflineDatabase {
  OfflineDatabase._();
  static final OfflineDatabase instance = OfflineDatabase._();

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    final dbPath = await getDatabasesPath();
    final fullPath = p.join(dbPath, 'nexora_erp_offline.db');
    _db = await openDatabase(
      fullPath,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE workspace_cache (
            cache_key TEXT PRIMARY KEY,
            payload TEXT NOT NULL,
            updated_at INTEGER NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE sync_queue (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            op_key TEXT NOT NULL UNIQUE,
            payload TEXT NOT NULL,
            created_at INTEGER NOT NULL,
            retries INTEGER NOT NULL DEFAULT 0,
            last_error TEXT
          )
        ''');
        await db.execute(
          'CREATE INDEX idx_sync_queue_created ON sync_queue(created_at)',
        );
      },
    );
    return _db!;
  }

  Future<void> saveWorkspaceSnapshot(
    String cacheKey,
    Map<String, dynamic> data,
  ) async {
    final db = await database;
    await db.insert('workspace_cache', {
      'cache_key': cacheKey,
      'payload': jsonEncode(data),
      'updated_at': DateTime.now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<({Map<String, dynamic> data, int updatedAt})?> loadWorkspaceSnapshot(
    String cacheKey,
  ) async {
    final db = await database;
    final rows = await db.query(
      'workspace_cache',
      where: 'cache_key = ?',
      whereArgs: [cacheKey],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final raw = rows.first['payload'] as String;
    final updatedAt = rows.first['updated_at'] as int;
    return (
      data: Map<String, dynamic>.from(jsonDecode(raw) as Map),
      updatedAt: updatedAt,
    );
  }

  Future<void> clearWorkspaceSnapshots() async {
    final db = await database;
    await db.delete('workspace_cache');
  }

  /// Upserts an offline operation by `opKey` to prevent duplicate entries.
  Future<void> enqueueOperation(String opKey, dynamic payload) async {
    final db = await database;
    await db.insert('sync_queue', {
      'op_key': opKey,
      'payload': jsonEncode(payload),
      'created_at': DateTime.now().millisecondsSinceEpoch,
      'retries': 0,
      'last_error': null,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<QueuedOperation>> getPendingOperations() async {
    final db = await database;
    final rows = await db.query('sync_queue', orderBy: 'created_at ASC');
    return rows.map((row) {
      return QueuedOperation(
        id: row['id'] as int,
        opKey: row['op_key'] as String,
        payload: jsonDecode(row['payload'] as String),
        createdAt: row['created_at'] as int,
        retries: row['retries'] as int,
        lastError: row['last_error'] as String?,
      );
    }).toList();
  }

  Future<int> pendingCount() async {
    final db = await database;
    final result = await db.rawQuery('SELECT COUNT(*) AS c FROM sync_queue');
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<void> removeOperation(int id) async {
    final db = await database;
    await db.delete('sync_queue', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> markRetryFailure(int id, String error) async {
    final db = await database;
    await db.rawUpdate(
      'UPDATE sync_queue SET retries = retries + 1, last_error = ? WHERE id = ?',
      [error, id],
    );
  }

  Future<void> clearSyncQueue() async {
    final db = await database;
    await db.delete('sync_queue');
  }
}
