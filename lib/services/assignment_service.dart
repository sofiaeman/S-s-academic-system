import 'package:sqflite/sqflite.dart';

import '../core/database/database_helper.dart';
import '../core/database/database_schema.dart';
import '../models/assignment.dart';

class AssignmentService {
  AssignmentService({DatabaseHelper? dbHelper})
    : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  final DatabaseHelper _dbHelper;

  Future<List<Assignment>> getAllAssignments() async {
    try {
      final db = await _dbHelper.database;
      final rows = await db.rawQuery('''
        SELECT a.*, c.name AS course_name, c.code AS course_code
        FROM ${DatabaseSchema.tableAssignments} a
        INNER JOIN ${DatabaseSchema.tableCourses} c ON c.id = a.course_id
        ORDER BY a.is_completed ASC, a.due_date ASC
      ''');
      return rows.map(Assignment.fromMap).toList();
    } catch (e) {
      throw AppDatabaseException('Failed to load assignments.', e);
    }
  }

  Future<List<Assignment>> getPendingAssignments() async =>
      (await getAllAssignments()).where((item) => !item.isCompleted).toList();

  Future<List<Assignment>> getCompletedAssignments() async =>
      (await getAllAssignments()).where((item) => item.isCompleted).toList();

  Future<Assignment> addAssignment({
    required int courseId,
    required String title,
    required String description,
    required DateTime dueDate,
  }) async {
    final normalizedTitle = title.trim();
    final normalizedDescription = description.trim();
    if (courseId <= 0) {
      throw AppDatabaseException('Please select a course.');
    }
    if (normalizedTitle.isEmpty) {
      throw AppDatabaseException('Assignment title is required.');
    }
    if (normalizedDescription.isEmpty) {
      throw AppDatabaseException('Assignment description is required.');
    }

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

      final assignment = Assignment(
        courseId: courseId,
        title: normalizedTitle,
        description: normalizedDescription,
        dueDate: DateTime(dueDate.year, dueDate.month, dueDate.day),
        isCompleted: false,
        createdAt: DateTime.now(),
      );
      final id = await db.insert(
        DatabaseSchema.tableAssignments,
        assignment.toMap(),
      );
      final rows = await db.rawQuery(
        '''
        SELECT a.*, c.name AS course_name, c.code AS course_code
        FROM ${DatabaseSchema.tableAssignments} a
        INNER JOIN ${DatabaseSchema.tableCourses} c ON c.id = a.course_id
        WHERE a.id = ?
      ''',
        [id],
      );
      return Assignment.fromMap(rows.first);
    } on DatabaseException catch (e) {
      throw AppDatabaseException('Failed to add assignment.', e);
    } catch (e) {
      if (e is AppDatabaseException) rethrow;
      throw AppDatabaseException('Failed to add assignment.', e);
    }
  }

  Future<Assignment> updateAssignment(Assignment existing) async {
    if (existing.id == null) {
      throw AppDatabaseException('Cannot update an unsaved assignment.');
    }
    if (existing.title.trim().isEmpty) {
      throw AppDatabaseException('Assignment title is required.');
    }
    if (existing.description.trim().isEmpty) {
      throw AppDatabaseException('Assignment description is required.');
    }

    final updated = existing.copyWith(
      title: existing.title.trim(),
      description: existing.description.trim(),
      dueDate: DateTime(
        existing.dueDate.year,
        existing.dueDate.month,
        existing.dueDate.day,
      ),
    );
    try {
      final db = await _dbHelper.database;
      final count = await db.update(
        DatabaseSchema.tableAssignments,
        updated.toMap(),
        where: 'id = ?',
        whereArgs: [updated.id],
      );
      if (count == 0) {
        throw AppDatabaseException('Assignment record was not found.');
      }
      return updated;
    } catch (e) {
      if (e is AppDatabaseException) rethrow;
      throw AppDatabaseException('Failed to update assignment.', e);
    }
  }

  Future<void> deleteAssignment(int assignmentId) async {
    try {
      final db = await _dbHelper.database;
      final count = await db.delete(
        DatabaseSchema.tableAssignments,
        where: 'id = ?',
        whereArgs: [assignmentId],
      );
      if (count == 0) {
        throw AppDatabaseException('Assignment record was not found.');
      }
    } catch (e) {
      if (e is AppDatabaseException) rethrow;
      throw AppDatabaseException('Failed to delete assignment.', e);
    }
  }

  Future<Assignment> setCompleted({
    required Assignment assignment,
    required bool isCompleted,
  }) async {
    if (assignment.id == null) {
      throw AppDatabaseException('Cannot update an unsaved assignment.');
    }
    try {
      final db = await _dbHelper.database;
      final count = await db.update(
        DatabaseSchema.tableAssignments,
        {'is_completed': isCompleted ? 1 : 0},
        where: 'id = ?',
        whereArgs: [assignment.id],
      );
      if (count == 0) {
        throw AppDatabaseException('Assignment record was not found.');
      }
      return assignment.copyWith(isCompleted: isCompleted);
    } catch (e) {
      if (e is AppDatabaseException) rethrow;
      throw AppDatabaseException('Failed to update assignment status.', e);
    }
  }
}
