import '../core/database/database_helper.dart';
import '../core/database/database_schema.dart';
import '../models/study_note.dart';

class StudyNotesService {
  Future<List<StudyNote>> getNotes(int courseId, {String search = ''}) async {
    if (courseId <= 0) return const [];
    final db = await DatabaseHelper.instance.database;
    final query = search.trim();
    if (query.isEmpty) {
      final rows = await db.query(
        DatabaseSchema.tableStudyNotes,
        where: 'course_id = ?',
        whereArgs: [courseId],
        orderBy: 'updated_at DESC',
      );
      return rows.map(StudyNote.fromMap).toList();
    }
    final term = '%${query.toLowerCase()}%';
    final rows = await db.rawQuery(
      '''
      SELECT * FROM ${DatabaseSchema.tableStudyNotes}
      WHERE course_id = ? AND (
        LOWER(title) LIKE ? OR LOWER(content) LIKE ?
      )
      ORDER BY updated_at DESC
      ''',
      [courseId, term, term],
    );
    return rows.map(StudyNote.fromMap).toList();
  }

  Future<void> addNote(StudyNote note) async {
    if (note.courseId <= 0) throw ArgumentError('A valid subject is required');
    if (note.title.trim().isEmpty) {
      throw ArgumentError('Note title is required');
    }
    if (note.content.trim().isEmpty) {
      throw ArgumentError('Note content is required');
    }
    final db = await DatabaseHelper.instance.database;
    await db.insert(DatabaseSchema.tableStudyNotes, note.toMap());
  }

  Future<void> updateNote(StudyNote note) async {
    if (note.id == null) throw ArgumentError('Note ID is required');
    if (note.title.trim().isEmpty) {
      throw ArgumentError('Note title is required');
    }
    if (note.content.trim().isEmpty) {
      throw ArgumentError('Note content is required');
    }
    final db = await DatabaseHelper.instance.database;
    await db.update(
      DatabaseSchema.tableStudyNotes,
      note.toMap(),
      where: 'id = ?',
      whereArgs: [note.id],
    );
  }

  Future<void> deleteNote(int id) async {
    final db = await DatabaseHelper.instance.database;
    await db.delete(
      DatabaseSchema.tableStudyNotes,
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
