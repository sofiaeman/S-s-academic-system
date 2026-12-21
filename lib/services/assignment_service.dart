import '../core/database/database_helper.dart';
import '../core/database/database_schema.dart';
import '../models/assignment.dart';

/// Handles SQLite CRUD and completion status updates for assignments.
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
        ORDER BY a.is_completed ASC, a.due_date ASC, a.id DESC
      ''');
      return rows.map(Assignment.fromMap).toList();
    } catch (e) {
      throw AppDatabaseException('Failed to load assignments.', e);
    }
  }

  Future<Assignment> addAssignment({
    required int courseId,
    required String title,
    required String description,
    required DateTime dueDate,
  }) async {
    final trimmedTitle = title.trim();
    final trimmedDesc = description.trim();
    if (trimmedTitle.isEmpty) {
      throw AppDatabaseException('Assignment title is required.');
    }

    try {
      final db = await _dbHelper.database;
      final assignment = Assignment(
        courseId: courseId,
        title: trimmedTitle,
        description: trimmedDesc,
        dueDate: DateTime(dueDate.year, dueDate.month, dueDate.day),
        isCompleted: false,
        createdAt: DateTime.now(),
      );
      final id = await db.insert(
        DatabaseSchema.tableAssignments,
        assignment.toMap(),
      );
      return assignment.copyWith(id: id);
    } catch (e) {
      throw AppDatabaseException('Failed to add assignment.', e);
    }
  }

  Future<Assignment> updateAssignment(Assignment existing) async {
    if (existing.id == null) {
      throw AppDatabaseException('Cannot update an unsaved assignment.');
    }
    final trimmedTitle = existing.title.trim();
    if (trimmedTitle.isEmpty) {
      throw AppDatabaseException('Assignment title is required.');
    }

    try {
      final db = await _dbHelper.database;
      final updated = existing.copyWith(
        title: trimmedTitle,
        description: existing.description.trim(),
        dueDate: DateTime(
          existing.dueDate.year,
          existing.dueDate.month,
          existing.dueDate.day,
        ),
      );
      final count = await db.update(
        DatabaseSchema.tableAssignments,
        updated.toMap(),
        where: 'id = ?',
        whereArgs: [updated.id],
      );
      if (count == 0) {
        throw AppDatabaseException('Assignment record not found.');
      }
      return updated;
    } catch (e) {
      if (e is AppDatabaseException) rethrow;
      throw AppDatabaseException('Failed to update assignment.', e);
    }
  }

  Future<void> toggleCompletion(int assignmentId, bool isCompleted) async {
    try {
      final db = await _dbHelper.database;
      final count = await db.update(
        DatabaseSchema.tableAssignments,
        {'is_completed': isCompleted ? 1 : 0},
        where: 'id = ?',
        whereArgs: [assignmentId],
      );
      if (count == 0) {
        throw AppDatabaseException('Assignment record not found.');
      }
    } catch (e) {
      if (e is AppDatabaseException) rethrow;
      throw AppDatabaseException('Failed to update assignment status.', e);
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
        throw AppDatabaseException('Assignment record not found.');
      }
    } catch (e) {
      if (e is AppDatabaseException) rethrow;
      throw AppDatabaseException('Failed to delete assignment.', e);
    }
  }
}
