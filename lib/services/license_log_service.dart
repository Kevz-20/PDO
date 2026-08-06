import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/issued_license_record.dart';

/// Local-only SQLite log of licenses this PDO has issued. Purely for
/// the PDO's own reference (date, trial length, method) — never
/// synced, and not part of license verification. Carries no recipient
/// identity.
class LicenseLogService {
  static const _dbName = 'pdo_license_log.db';
  static const _dbVersion = 2;
  static const _table = 'issued_licenses';

  Database? _db;

  Future<Database> _database() async {
    final existing = _db;
    if (existing != null) return existing;

    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, _dbName);
    final db = await openDatabase(
      path,
      version: _dbVersion,
      onCreate: (db, version) => db.execute(_createTableSql),
      onUpgrade: (db, oldVersion, newVersion) async {
        // Pre-release app, no user data to preserve across schema changes.
        await db.execute('DROP TABLE IF EXISTS $_table');
        await db.execute(_createTableSql);
      },
    );
    _db = db;
    return db;
  }

  static const _createTableSql = '''
    CREATE TABLE $_table (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      license_id TEXT NOT NULL,
      method TEXT NOT NULL,
      trial_days INTEGER NOT NULL,
      issued_at TEXT NOT NULL,
      key_id INTEGER NOT NULL,
      manual_short_ref INTEGER,
      manual_code TEXT,
      qr_payload TEXT
    )
  ''';

  Future<int> insert(IssuedLicenseRecord record) async {
    final db = await _database();
    final map = record.toMap()..remove('id');
    return db.insert(_table, map);
  }

  Future<List<IssuedLicenseRecord>> listAll() async {
    final db = await _database();
    final rows = await db.query(_table, orderBy: 'issued_at DESC');
    return rows.map(IssuedLicenseRecord.fromMap).toList();
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }
}
