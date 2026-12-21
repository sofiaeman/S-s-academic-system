import 'package:sqflite/sqflite.dart';

import '../core/database/database_helper.dart';
import '../core/database/database_schema.dart';
import '../models/examination.dart';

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
        ORDER BY e.exam_date ASC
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
    _validateInput(
      courseId: courseId,
      title: title,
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

      final examination = Examination(
        courseId: courseId,
        title: title.trim(),
        examDate: DateTime(examDate.year, examDate.month, examDate.day),
        maxMarks: maxMarks,
        obtainedMarks: obtainedMarks,
        createdAt: DateTime.now(),
      );
      final id = await db.insert(
        DatabaseSchema.tableExaminations,
        examination.toMap(),
      );
      final rows = await db.rawQuery(
        '''
        SELECT e.*, c.name AS course_name, c.code AS course_code
        FROM ${DatabaseSchema.tableExaminations} e
        INNER JOIN ${DatabaseSchema.tableCourses} c ON c.id = e.course_id
        WHERE e.id = ?
      ''',
        [id],
      );
      return Examination.fromMap(rows.first);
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
    _validateInput(
      courseId: existing.courseId,
      title: existing.title,
      maxMarks: existing.maxMarks,
      obtainedMarks: existing.obtainedMarks,
    );

    final updated = existing.copyWith(
      title: existing.title.trim(),
      examDate: DateTime(
        existing.examDate.year,
        existing.examDate.month,
        existing.examDate.day,
      ),
    );
    try {
      final db = await _dbHelper.database;
      final count = await db.update(
        DatabaseSchema.tableExaminations,
        updated.toMap(),
        where: 'id = ?',
        whereArgs: [updated.id],
      );
      if (count == 0) {
        throw AppDatabaseException('Examination record was not found.');
      }
      return updated;
    } catch (e) {
      if (e is AppDatabaseException) rethrow;
      throw AppDatabaseException('Failed to update examination.', e);
    }
  }

  Future<void> deleteExamination(int examinationId) async {
    try {
      final db = await _dbHelper.database;
      final count = await db.delete(
        DatabaseSchema.tableExaminations,
        where: 'id = ?',
        whereArgs: [examinationId],
      );
      if (count == 0) {
        throw AppDatabaseException('Examination record was not found.');
      }
    } catch (e) {
      if (e is AppDatabaseException) rethrow;
      throw AppDatabaseException('Failed to delete examination.', e);
    }
  }

  void _validateInput({
    required int courseId,
    required String title,
    required double maxMarks,
    required double? obtainedMarks,
  }) {
    if (courseId <= 0) {
      throw AppDatabaseException('Please select a course.');
    }
    if (title.trim().isEmpty) {
      throw AppDatabaseException('Examination name is required.');
    }
    if (maxMarks <= 0) {
      throw AppDatabaseException('Maximum marks must be greater than zero.');
    }
    if (obtainedMarks != null &&
        (obtainedMarks < 0 || obtainedMarks > maxMarks)) {
      throw AppDatabaseException(
        'Obtained marks must be between 0 and $maxMarks.',
      );
    }
  }
}
