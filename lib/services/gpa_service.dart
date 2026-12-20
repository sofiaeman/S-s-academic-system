import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../core/constants/app_constants.dart';
import '../core/database/database_helper.dart';
import '../core/database/database_schema.dart';
import '../models/semester_result.dart';

class GpaService {
  GpaService({DatabaseHelper? dbHelper, Map<String, double>? gradeScale})
    : _dbHelper = dbHelper ?? DatabaseHelper.instance,
      gradeScale = Map.unmodifiable(
        gradeScale ?? AppConstants.defaultGradePoints,
      );

  final DatabaseHelper _dbHelper;
  final Map<String, double> gradeScale;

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
        orderBy: 'updated_at ASC',
      );
      return rows.map(SemesterResult.fromMap).toList();
    } catch (e) {
      throw AppDatabaseException('Failed to load semester results.', e);
    }
  }

  Future<SemesterResult> saveSemesterResult({
    required String semesterName,
    required double gpa,
    required double creditHours,
  }) async {
    final normalizedName = semesterName.trim();
    if (normalizedName.isEmpty) {
      throw AppDatabaseException('Semester name is required.');
    }
    if (creditHours <= 0) {
      throw AppDatabaseException('Credit hours must be greater than zero.');
    }
    if (gpa < 0) {
      throw AppDatabaseException('GPA cannot be negative.');
    }

    final qualityPoints = gpa * creditHours;
    final result = SemesterResult(
      semesterName: normalizedName,
      gpa: gpa,
      creditHours: creditHours,
      qualityPoints: qualityPoints,
      updatedAt: DateTime.now(),
    );

    try {
      final db = await _dbHelper.database;
      final existing = await db.query(
        DatabaseSchema.tableSemesterResults,
        columns: ['id'],
        where: 'semester_name = ?',
        whereArgs: [normalizedName],
        limit: 1,
      );
      if (existing.isEmpty) {
        final id = await db.insert(
          DatabaseSchema.tableSemesterResults,
          result.toMap(),
        );
        return result.copyWith(id: id);
      }

      final id = existing.first['id'] as int;
      await db.update(
        DatabaseSchema.tableSemesterResults,
        result.copyWith(id: id).toMap(),
        where: 'id = ?',
        whereArgs: [id],
      );
      return result.copyWith(id: id);
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) {
        throw AppDatabaseException(
          'A result for $normalizedName already exists.',
          e,
        );
      }
      throw AppDatabaseException('Failed to save semester result.', e);
    } catch (e) {
      if (e is AppDatabaseException) rethrow;
      throw AppDatabaseException('Failed to save semester result.', e);
    }
  }

  Future<void> deleteSemesterResult(int semesterResultId) async {
    try {
      final db = await _dbHelper.database;
      final count = await db.delete(
        DatabaseSchema.tableSemesterResults,
        where: 'id = ?',
        whereArgs: [semesterResultId],
      );
      if (count == 0) {
        throw AppDatabaseException('Semester record was not found.');
      }
    } catch (e) {
      if (e is AppDatabaseException) rethrow;
      throw AppDatabaseException('Failed to delete semester result.', e);
    }
  }
}
