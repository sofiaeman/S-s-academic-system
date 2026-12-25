import '../core/database/database_helper.dart';
import '../core/database/database_schema.dart';
import '../models/study_session.dart';

class StudyPlannerService {
  bool sessionsOverlap({
    required int newStart,
    required int newEnd,
    required int existingStart,
    required int existingEnd,
  }) {
    return newStart < existingEnd && newEnd > existingStart;
  }

  Future<List<StudySession>> getSessions() async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(
      DatabaseSchema.tableStudySessions,
      orderBy: 'day_of_week ASC, start_minutes ASC, end_minutes ASC',
    );
    return rows.map(StudySession.fromMap).toList();
  }

  Future<void> addSession(StudySession session) async {
    _validateSession(session);
    await _rejectOverlap(session);
    final db = await DatabaseHelper.instance.database;
    await db.insert(DatabaseSchema.tableStudySessions, session.toMap());
  }

  Future<void> updateSession(StudySession session) async {
    if (session.id == null) throw ArgumentError('Session ID is required');
    _validateSession(session);
    await _rejectOverlap(session);
    final db = await DatabaseHelper.instance.database;
    await db.update(
      DatabaseSchema.tableStudySessions,
      session.toMap(),
      where: 'id = ?',
      whereArgs: [session.id],
    );
  }

  Future<void> deleteSession(int id) async {
    final db = await DatabaseHelper.instance.database;
    await db.delete(
      DatabaseSchema.tableStudySessions,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  void _validateSession(StudySession session) {
    if (session.courseId <= 0) {
      throw ArgumentError('A valid subject is required');
    }
    if (session.dayOfWeek < 1 || session.dayOfWeek > 7) {
      throw ArgumentError('A valid day is required');
    }
    if (session.startMinutes >= session.endMinutes) {
      throw ArgumentError('Start time must be earlier than end time');
    }
  }

  Future<void> _rejectOverlap(StudySession session) async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(
      DatabaseSchema.tableStudySessions,
      where: 'day_of_week = ?',
      whereArgs: [session.dayOfWeek],
    );
    for (final row in rows) {
      final existing = StudySession.fromMap(row);
      if (session.id != null && existing.id == session.id) continue;
      if (sessionsOverlap(
        newStart: session.startMinutes,
        newEnd: session.endMinutes,
        existingStart: existing.startMinutes,
        existingEnd: existing.endMinutes,
      )) {
        throw ArgumentError(
          'This time overlaps an existing session on the same day',
        );
      }
    }
  }
}
