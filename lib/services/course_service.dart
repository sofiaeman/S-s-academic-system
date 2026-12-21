import 'package:sqflite/sqflite.dart';

import '../core/database/database_helper.dart';
import '../core/database/database_schema.dart';
import '../models/course.dart';

/// Handles SQLite CRUD operations and duplicate checks for registered courses.
class CourseService {
  CourseService({DatabaseHelper? dbHelper})
    : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  final DatabaseHelper _dbHelper;

  Future<List<Course>> getAllCourses() async {
    try {
      final db = await _dbHelper.database;
      final rows = await db.query(
        DatabaseSchema.tableCourses,
        orderBy: 'semester DESC, code ASC',
      );
      return rows.map(Course.fromMap).toList();
    } catch (e) {
      throw AppDatabaseException('Failed to load courses.', e);
    }
  }

  Future<Course> addCourse({
    required String name,
    required String code,
    required double creditHours,
    required String semester,
  }) async {
    final normalizedName = name.trim();
    final normalizedCode = code.trim().toUpperCase();
    final normalizedSemester = semester.trim();

    _validateCourseInput(
      name: normalizedName,
      code: normalizedCode,
      creditHours: creditHours,
      semester: normalizedSemester,
    );

    try {
      final db = await _dbHelper.database;
      final duplicate = await _hasDuplicateCodeInSemester(
        db,
        code: normalizedCode,
        semester: normalizedSemester,
      );
      if (duplicate) {
        throw AppDatabaseException(
          'Course code $normalizedCode already exists in $normalizedSemester.',
        );
      }

      final course = Course(
        name: normalizedName,
        code: normalizedCode,
        creditHours: creditHours,
        semester: normalizedSemester,
        createdAt: DateTime.now(),
      );
      final id = await db.insert(DatabaseSchema.tableCourses, course.toMap());
      return course.copyWith(id: id);
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) {
        throw AppDatabaseException(
          'Course code $normalizedCode already exists in $normalizedSemester.',
          e,
        );
      }
      throw AppDatabaseException('Failed to add course.', e);
    } catch (e) {
      if (e is AppDatabaseException) rethrow;
      throw AppDatabaseException('Failed to add course.', e);
    }
  }

  Future<Course> updateCourse(Course existing) async {
    if (existing.id == null) {
      throw AppDatabaseException('Cannot update an unsaved course.');
    }

    final normalizedName = existing.name.trim();
    final normalizedCode = existing.code.trim().toUpperCase();
    final normalizedSemester = existing.semester.trim();

    _validateCourseInput(
      name: normalizedName,
      code: normalizedCode,
      creditHours: existing.creditHours,
      semester: normalizedSemester,
    );

    try {
      final db = await _dbHelper.database;
      final duplicate = await _hasDuplicateCodeInSemester(
        db,
        code: normalizedCode,
        semester: normalizedSemester,
        excludeId: existing.id,
      );
      if (duplicate) {
        throw AppDatabaseException(
          'Another course with code $normalizedCode already exists in $normalizedSemester.',
        );
      }

      final updated = existing.copyWith(
        name: normalizedName,
        code: normalizedCode,
        semester: normalizedSemester,
      );
      final count = await db.update(
        DatabaseSchema.tableCourses,
        updated.toMap(),
        where: 'id = ?',
        whereArgs: [updated.id],
      );
      if (count == 0) {
        throw AppDatabaseException('Course record was not found.');
      }
      return updated;
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) {
        throw AppDatabaseException(
          'Course code $normalizedCode already exists in $normalizedSemester.',
          e,
        );
      }
      throw AppDatabaseException('Failed to update course.', e);
    } catch (e) {
      if (e is AppDatabaseException) rethrow;
      throw AppDatabaseException('Failed to update course.', e);
    }
  }

  Future<void> deleteCourse(int courseId) async {
    try {
      final db = await _dbHelper.database;
      final count = await db.delete(
        DatabaseSchema.tableCourses,
        where: 'id = ?',
        whereArgs: [courseId],
      );
      if (count == 0) {
        throw AppDatabaseException('Course record was not found.');
      }
    } catch (e) {
      if (e is AppDatabaseException) rethrow;
      throw AppDatabaseException('Failed to delete course.', e);
    }
  }

  void _validateCourseInput({
    required String name,
    required String code,
    required double creditHours,
    required String semester,
  }) {
    if (name.isEmpty) {
      throw AppDatabaseException('Course name is required.');
    }
    if (code.isEmpty) {
      throw AppDatabaseException('Course code is required.');
    }
    if (creditHours <= 0 || creditHours > 12) {
      throw AppDatabaseException(
        'Credit hours must be greater than 0 and at most 12.',
      );
    }
    if (semester.isEmpty) {
      throw AppDatabaseException('Semester is required.');
    }
  }

  Future<bool> _hasDuplicateCodeInSemester(
    Database db, {
    required String code,
    required String semester,
    int? excludeId,
  }) async {
    final whereClause = excludeId == null
        ? 'LOWER(code) = LOWER(?) AND LOWER(semester) = LOWER(?)'
        : 'LOWER(code) = LOWER(?) AND LOWER(semester) = LOWER(?) AND id != ?';
    final whereArgs = excludeId == null
        ? <Object>[code, semester]
        : <Object>[code, semester, excludeId];

    final rows = await db.query(
      DatabaseSchema.tableCourses,
      columns: ['id'],
      where: whereClause,
      whereArgs: whereArgs,
      limit: 1,
    );
    return rows.isNotEmpty;
  }
}
