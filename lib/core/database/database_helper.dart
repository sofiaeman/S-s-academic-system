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
        if (oldVersion < 2) {
          await db.execute('''
            CREATE TABLE IF NOT EXISTS study_sessions (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              course_id INTEGER NOT NULL,
              day_of_week INTEGER NOT NULL CHECK (day_of_week BETWEEN 1 AND 7),
              start_minutes INTEGER NOT NULL CHECK (start_minutes >= 0 AND start_minutes < 1440),
              end_minutes INTEGER NOT NULL CHECK (end_minutes > 0 AND end_minutes <= 1440),
              location TEXT,
              created_at TEXT NOT NULL,
              FOREIGN KEY (course_id) REFERENCES courses(id) ON DELETE CASCADE,
              CHECK (start_minutes < end_minutes)
            )
          ''');
          await db.execute('''
            CREATE TABLE IF NOT EXISTS study_notes (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              course_id INTEGER NOT NULL,
              title TEXT NOT NULL,
              content TEXT NOT NULL,
              created_at TEXT NOT NULL,
              updated_at TEXT NOT NULL,
              FOREIGN KEY (course_id) REFERENCES courses(id) ON DELETE CASCADE
            )
          ''');
          await db.execute('''
            CREATE TABLE IF NOT EXISTS study_goals (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              course_id INTEGER NOT NULL,
              title TEXT NOT NULL,
              target_date TEXT NOT NULL,
              is_completed INTEGER NOT NULL DEFAULT 0 CHECK (is_completed IN (0, 1)),
              created_at TEXT NOT NULL,
              updated_at TEXT NOT NULL,
              FOREIGN KEY (course_id) REFERENCES courses(id) ON DELETE CASCADE
            )
          ''');
          await db.execute(
            'CREATE INDEX IF NOT EXISTS idx_study_sessions_course_day ON study_sessions(course_id, day_of_week)',
          );
          await db.execute(
            'CREATE INDEX IF NOT EXISTS idx_study_notes_course_updated ON study_notes(course_id, updated_at)',
          );
          await db.execute(
            'CREATE INDEX IF NOT EXISTS idx_study_goals_date ON study_goals(target_date)',
          );
        }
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
