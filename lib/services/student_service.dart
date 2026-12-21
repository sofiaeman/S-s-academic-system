import '../core/database/database_helper.dart';
import '../core/database/database_schema.dart';
import '../models/student.dart';

/// Handles SQLite persistence and validation for the student profile.
class StudentService {
  StudentService({DatabaseHelper? dbHelper})
    : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  final DatabaseHelper _dbHelper;

  Future<Student?> getProfile() async {
    try {
      final db = await _dbHelper.database;
      final rows = await db.query(
        DatabaseSchema.tableStudents,
        orderBy: 'id DESC',
        limit: 1,
      );
      if (rows.isEmpty) return null;
      return Student.fromMap(rows.first);
    } catch (e) {
      throw AppDatabaseException('Failed to load student profile.', e);
    }
  }

  Future<Student> saveProfile({
    int? existingId,
    required String name,
    required String rollNumber,
    required String department,
    required String semester,
  }) async {
    final trimmedName = name.trim();
    final trimmedRoll = rollNumber.trim();
    final trimmedDept = department.trim();
    final trimmedSemester = semester.trim();

    if (trimmedName.isEmpty ||
        trimmedRoll.isEmpty ||
        trimmedDept.isEmpty ||
        trimmedSemester.isEmpty) {
      throw AppDatabaseException('All profile fields are required.');
    }

    final now = DateTime.now();
    final profile = Student(
      id: existingId,
      name: trimmedName,
      rollNumber: trimmedRoll,
      department: trimmedDept,
      semester: trimmedSemester,
      updatedAt: now,
    );

    try {
      final db = await _dbHelper.database;
      if (existingId != null) {
        await db.update(
          DatabaseSchema.tableStudents,
          profile.toMap(),
          where: 'id = ?',
          whereArgs: [existingId],
        );
        return profile;
      } else {
        final existing = await getProfile();
        if (existing != null && existing.id != null) {
          final updated = profile.copyWith(id: existing.id);
          await db.update(
            DatabaseSchema.tableStudents,
            updated.toMap(),
            where: 'id = ?',
            whereArgs: [existing.id],
          );
          return updated;
        }
        final id = await db.insert(
          DatabaseSchema.tableStudents,
          profile.toMap(),
        );
        return profile.copyWith(id: id);
      }
    } catch (e) {
      if (e is AppDatabaseException) rethrow;
      throw AppDatabaseException('Failed to save student profile.', e);
    }
  }
}
