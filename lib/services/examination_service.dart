import 'package:sqflite/sqflite.dart';

import '../core/database/database_helper.dart';
import '../core/database/database_schema.dart';
import '../models/examination.dart';

/// Handles SQLite CRUD, scheduling filters and mark validation for examinations.
class ExaminationService {
  ExaminationService({DatabaseHelper? dbHelper})
    : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  final DatabaseHelper _dbHelper;

  Future<List<Examination>> getAllExaminations() async {
    try {
      final db = await _dbHelper.database;
      final rows = await db.rawQuery('''
        SELECT e.*, c.name AS course_name, c.code AS course_code
        FROM ${DatabaseSchema.tableExaminations} e
        INNER JOIN ${DatabaseSchema.tableCourses} c ON c.id = e.course_id
        ORDER BY e.exam_date ASC, e.id DESC
      ''');
      return rows.map(Examination.fromMap).toList();
    } catch (e) {
      throw AppDatabaseException('Failed to load examinations.', e);
    }
  }

  Future<List<Examination>> getUpcomingExaminations() async =>
      (await getAllExaminations()).where((item) => item.isUpcoming()).toList();

  Future<List<Examination>> getExaminationHistory() async =>
      (await getAllExaminations()).where((item) => !item.isUpcoming()).toList();

  Future<Examination> addExamination({
    required int courseId,
    required String title,
    required DateTime examDate,
    required double maxMarks,
    double? obtainedMarks,
  }) async {
    final trimmedTitle = title.trim();
    _validateExam(
      courseId: courseId,
      title: trimmedTitle,
      maxMarks: maxMarks,
      obtainedMarks: obtainedMarks,
    );

    try {
      final db = await _dbHelper.database;
      final course = await db.query(
        DatabaseSchema.tableCourses,
        columns: ['id'],
        where: 'id = ?',
        whereArgs: [courseId],
        limit: 1,
      );
      if (course.isEmpty) {
        throw AppDatabaseException('The selected course no longer exists.');
      }

      final exam = Examination(
        courseId: courseId,
        title: trimmedTitle,
        examDate: DateTime(examDate.year, examDate.month, examDate.day),
        maxMarks: maxMarks,
        obtainedMarks: obtainedMarks,
        createdAt: DateTime.now(),
      );
      final id = await db.insert(
        DatabaseSchema.tableExaminations,
        exam.toMap(),
      );
      return exam.copyWith(id: id);
    } on DatabaseException catch (e) {
      throw AppDatabaseException('Failed to add examination.', e);
    } catch (e) {
      if (e is AppDatabaseException) rethrow;
      throw AppDatabaseException('Failed to add examination.', e);
    }
  }

  Future<Examination> updateExamination(Examination existing) async {
    if (existing.id == null) {
      throw AppDatabaseException('Cannot update an unsaved examination.');
    }
    final trimmedTitle = existing.title.trim();
    _validateExam(
      courseId: existing.courseId,
      title: trimmedTitle,
      maxMarks: existing.maxMarks,
      obtainedMarks: existing.obtainedMarks,
    );

    try {
      final db = await _dbHelper.database;
      final updated = existing.copyWith(
        title: trimmedTitle,
        examDate: DateTime(
          existing.examDate.year,
          existing.examDate.month,
          existing.examDate.day,
        ),
      );
      final count = await db.update(
        DatabaseSchema.tableExaminations,
        updated.toMap(),
        where: 'id = ?',
        whereArgs: [updated.id],
      );
      if (count == 0) {
        throw AppDatabaseException('Examination record not found.');
      }
      return updated;
    } catch (e) {
      if (e is AppDatabaseException) rethrow;
      throw AppDatabaseException('Failed to update examination.', e);
    }
  }

  Future<void> deleteExamination(int examId) async {
    try {
      final db = await _dbHelper.database;
      final count = await db.delete(
        DatabaseSchema.tableExaminations,
        where: 'id = ?',
        whereArgs: [examId],
      );
      if (count == 0) {
        throw AppDatabaseException('Examination record not found.');
      }
    } catch (e) {
      if (e is AppDatabaseException) rethrow;
      throw AppDatabaseException('Failed to delete examination.', e);
    }
  }

  void _validateExam({
    required int courseId,
    required String title,
    required double maxMarks,
    double? obtainedMarks,
  }) {
    if (courseId <= 0) {
      throw AppDatabaseException('Please select a course.');
    }
    if (title.isEmpty) {
      throw AppDatabaseException('Examination title is required.');
    }
    if (maxMarks <= 0) {
      throw AppDatabaseException('Maximum marks must be greater than 0.');
    }
    if (obtainedMarks != null) {
      if (obtainedMarks < 0) {
        throw AppDatabaseException('Obtained marks cannot be negative.');
      }
      if (obtainedMarks > maxMarks) {
        throw AppDatabaseException(
          'Obtained marks ($obtainedMarks) cannot exceed maximum marks ($maxMarks).',
        );
      }
    }
  }
}
