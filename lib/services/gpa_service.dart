import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../core/constants/app_constants.dart';
import '../core/database/database_helper.dart';
import '../core/database/database_schema.dart';
import '../models/semester_result.dart';

/// Handles GPA/CGPA calculations, grade-scale persistence and SQLite
/// persistence of semester results.
class GpaService {
  GpaService({DatabaseHelper? dbHelper, Map<String, double>? gradeScale})
    : _dbHelper = dbHelper ?? DatabaseHelper.instance,
      gradeScale = Map.unmodifiable(
        gradeScale ?? AppConstants.defaultGradePoints,
      );

  final DatabaseHelper _dbHelper;
  final Map<String, double> gradeScale;

  /// Pure formula: `Sum(Credit Hours * Grade Points) / Sum(Credit Hours)`.
  static double calculateSemesterGpa(Iterable<CourseGradeEntry> entries) {
    var credits = 0.0;
    var qualityPoints = 0.0;
    for (final entry in entries) {
      if (entry.creditHours <= 0) {
        throw ArgumentError('Credit hours must be greater than zero.');
      }
      if (entry.gradePoint < 0) {
        throw ArgumentError('Grade points cannot be negative.');
      }
      credits += entry.creditHours;
      qualityPoints += entry.qualityPoints;
    }
    if (credits == 0) return 0;
    return qualityPoints / credits;
  }

  /// Pure formula: `Sum(Semester Quality Points) / Sum(Semester Credit Hours)`.
  static double calculateCumulativeCgpa(Iterable<SemesterResult> semesters) {
    var credits = 0.0;
    var qualityPoints = 0.0;
    for (final semester in semesters) {
      if (semester.creditHours <= 0) {
        throw ArgumentError('Semester credit hours must be greater than zero.');
      }
      if (semester.qualityPoints < 0) {
        throw ArgumentError('Semester quality points cannot be negative.');
      }
      credits += semester.creditHours;
      qualityPoints += semester.qualityPoints;
    }
    if (credits == 0) return 0;
    return qualityPoints / credits;
  }

  Future<Map<String, double>> loadGradeScale() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(AppConstants.prefGradeScale);
    if (raw == null || raw.isEmpty) return gradeScale;
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final scale = <String, double>{};
      decoded.forEach((key, value) {
        final point = (value as num).toDouble();
        if (key.trim().isNotEmpty && point >= 0) {
          scale[key.trim().toUpperCase()] = point;
        }
      });
      return scale.isEmpty ? gradeScale : Map.unmodifiable(scale);
    } catch (_) {
      return gradeScale;
    }
  }

  Future<void> saveGradeScale(Map<String, double> scale) async {
    if (scale.isEmpty) {
      throw AppDatabaseException('Grade scale cannot be empty.');
    }
    for (final entry in scale.entries) {
      if (entry.key.trim().isEmpty || entry.value < 0) {
        throw AppDatabaseException('Grade scale contains invalid values.');
      }
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConstants.prefGradeScale, jsonEncode(scale));
  }

  Future<List<SemesterResult>> getSemesterResults() async {
    try {
      final db = await _dbHelper.database;
      final rows = await db.query(
        DatabaseSchema.tableSemesterResults,
        orderBy: 'id ASC',
      );
      return rows.map(SemesterResult.fromMap).toList();
    } catch (e) {
      throw AppDatabaseException('Failed to load semester results.', e);
    }
  }

  Future<SemesterResult> saveSemesterResult({
    int? existingId,
    required String semesterName,
    required double gpa,
    required double creditHours,
  }) async {
    final trimmedName = semesterName.trim();
    if (trimmedName.isEmpty) {
      throw AppDatabaseException('Semester name is required.');
    }
    if (creditHours <= 0) {
      throw AppDatabaseException('Credit hours must be greater than 0.');
    }
    if (gpa < 0) {
      throw AppDatabaseException('GPA cannot be negative.');
    }

    final qualityPoints = gpa * creditHours;
    final record = SemesterResult(
      id: existingId,
      semesterName: trimmedName,
      gpa: gpa,
      creditHours: creditHours,
      qualityPoints: qualityPoints,
      updatedAt: DateTime.now(),
    );

    try {
      final db = await _dbHelper.database;
      if (existingId != null) {
        final count = await db.update(
          DatabaseSchema.tableSemesterResults,
          record.toMap(),
          where: 'id = ?',
          whereArgs: [existingId],
        );
        if (count == 0) {
          throw AppDatabaseException('Semester record not found.');
        }
        return record;
      }

      // Upsert smoothly if the same semester name is saved from the calculator.
      final existing = await db.query(
        DatabaseSchema.tableSemesterResults,
        columns: ['id'],
        where: 'LOWER(semester_name) = LOWER(?)',
        whereArgs: [trimmedName],
        limit: 1,
      );

      if (existing.isNotEmpty) {
        final id = existing.first['id'] as int;
        final updated = record.copyWith(id: id);
        await db.update(
          DatabaseSchema.tableSemesterResults,
          updated.toMap(),
          where: 'id = ?',
          whereArgs: [id],
        );
        return updated;
      }

      final id = await db.insert(
        DatabaseSchema.tableSemesterResults,
        record.toMap(),
      );
      return record.copyWith(id: id);
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) {
        throw AppDatabaseException(
          'A record for "$trimmedName" already exists.',
          e,
        );
      }
      throw AppDatabaseException('Failed to save semester result.', e);
    } catch (e) {
      if (e is AppDatabaseException) rethrow;
      throw AppDatabaseException('Failed to save semester result.', e);
    }
  }

  Future<void> deleteSemesterResult(int id) async {
    try {
      final db = await _dbHelper.database;
      final count = await db.delete(
        DatabaseSchema.tableSemesterResults,
        where: 'id = ?',
        whereArgs: [id],
      );
      if (count == 0) {
        throw AppDatabaseException('Semester record not found.');
      }
    } catch (e) {
      if (e is AppDatabaseException) rethrow;
      throw AppDatabaseException('Failed to delete semester result.', e);
    }
  }
}
