import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../constants/app_constants.dart';
import 'database_schema.dart';

/// Custom exception thrown for user-recoverable database errors.
class AppDatabaseException implements Exception {
  AppDatabaseException(this.message, [this.cause]);

  final String message;
  final Object? cause;

  @override
  String toString() => message;
}

/// Centralized singleton SQLite helper with foreign-key enforcement and
/// versioned schema migrations.
class DatabaseHelper {
  DatabaseHelper._internal();

  static final DatabaseHelper instance = DatabaseHelper._internal();

  Database? _database;

  Future<Database> get database async {
    final existing = _database;
    if (existing != null && existing.isOpen) {
      return existing;
    }
    _database = await _openDatabase();
    return _database!;
  }

  Future<Database> _openDatabase() async {
    final dbDir = await getDatabasesPath();
    final dbPath = p.join(dbDir, AppConstants.databaseName);

    return openDatabase(
      dbPath,
      version: AppConstants.databaseVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await _createSchema(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        // Future schema migrations go here incrementally by version.
      },
    );
  }

  Future<void> _createSchema(Database db) async {
    for (final sql in DatabaseSchema.createTableStatements) {
      await db.execute(sql);
    }
    for (final indexSql in DatabaseSchema.createIndexStatements) {
      await db.execute(indexSql);
    }
  }

  /// Exposed for unit testing with an isolated in-memory or custom DB.
  static Future<void> initializeSchema(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
    for (final sql in DatabaseSchema.createTableStatements) {
      await db.execute(sql);
    }
    for (final indexSql in DatabaseSchema.createIndexStatements) {
      await db.execute(indexSql);
    }
  }

  Future<void> close() async {
    final db = _database;
    if (db != null && db.isOpen) {
      await db.close();
      _database = null;
    }
  }
}
