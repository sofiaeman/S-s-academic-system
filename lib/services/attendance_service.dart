import 'package:intl/intl.dart';
import 'package:sqflite/sqflite.dart';

import '../core/database/database_helper.dart';
import '../core/database/database_schema.dart';
import '../models/attendance.dart';

/// Handles SQLite attendance recording, duplicate prevention, and summaries.
class AttendanceService {
  AttendanceService({DatabaseHelper? dbHelper})
    : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  final DatabaseHelper _dbHelper;
  static final DateFormat _dateKeyFormat = DateFormat('yyyy-MM-dd');

  static String formatDateKey(DateTime date) {
    final normalized = DateTime(date.year, date.month, date.day);
    return _dateKeyFormat.format(normalized);
  }

  /// Pure calculation helper: `(Present / Total Recorded) * 100`.
  static AttendanceSummary calculateSummary(
    Iterable<AttendanceRecord> records,
  ) {
    var present = 0;
    var total = 0;
    for (final record in records) {
      total++;
      if (record.status == AttendanceStatus.present) {
        present++;
      }
    }
    return AttendanceSummary(presentCount: present, totalCount: total);
  }

  Future<List<AttendanceRecord>> getAttendanceHistory({int? courseId}) async {
    try {
      final db = await _dbHelper.database;
      final where = courseId != null ? 'WHERE a.course_id = ?' : '';
      final args = courseId != null ? <Object>[courseId] : <Object>[];

      final rows = await db.rawQuery('''
        SELECT a.*, c.name AS course_name, c.code AS course_code
        FROM ${DatabaseSchema.tableAttendance} a
        INNER JOIN ${DatabaseSchema.tableCourses} c ON c.id = a.course_id
        $where
        ORDER BY a.date DESC, a.id DESC
      ''', args);

      return rows.map(AttendanceRecord.fromMap).toList();
    } catch (e) {
      throw AppDatabaseException('Failed to load attendance history.', e);
    }
  }

  Future<Map<int, AttendanceSummary>> getSummariesByCourse() async {
    try {
      final db = await _dbHelper.database;
      final rows = await db.rawQuery('''
        SELECT
          course_id,
          COUNT(*) AS total_count,
          SUM(CASE WHEN status = 'present' THEN 1 ELSE 0 END) AS present_count
        FROM ${DatabaseSchema.tableAttendance}
        GROUP BY course_id
      ''');

      final map = <int, AttendanceSummary>{};
      for (final row in rows) {
        final courseId = row['course_id'] as int;
        final total = (row['total_count'] as num).toInt();
        final present = (row['present_count'] as num?)?.toInt() ?? 0;
        map[courseId] = AttendanceSummary(
          presentCount: present,
          totalCount: total,
        );
      }
      return map;
    } catch (e) {
      throw AppDatabaseException('Failed to calculate course attendance.', e);
    }
  }

  Future<AttendanceSummary> getOverallSummary() async {
    try {
      final db = await _dbHelper.database;
      final rows = await db.rawQuery('''
        SELECT
          COUNT(*) AS total_count,
          SUM(CASE WHEN status = 'present' THEN 1 ELSE 0 END) AS present_count
        FROM ${DatabaseSchema.tableAttendance}
      ''');
      if (rows.isEmpty) {
        return const AttendanceSummary(presentCount: 0, totalCount: 0);
      }
      final row = rows.first;
      final total = (row['total_count'] as num?)?.toInt() ?? 0;
      final present = (row['present_count'] as num?)?.toInt() ?? 0;
      return AttendanceSummary(presentCount: present, totalCount: total);
    } catch (e) {
      throw AppDatabaseException('Failed to calculate overall attendance.', e);
    }
  }

  Future<AttendanceRecord> recordAttendance({
    required int courseId,
    required DateTime date,
    required AttendanceStatus status,
  }) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final selectedDay = DateTime(date.year, date.month, date.day);

    if (selectedDay.isAfter(today)) {
      throw AppDatabaseException('Cannot record attendance for a future date.');
    }

    final dateKey = formatDateKey(selectedDay);

    try {
      final db = await _dbHelper.database;
      final existing = await db.query(
        DatabaseSchema.tableAttendance,
        columns: ['id'],
        where: 'course_id = ? AND date = ?',
        whereArgs: [courseId, dateKey],
        limit: 1,
      );
      if (existing.isNotEmpty) {
        throw AppDatabaseException(
          'Attendance for this course on $dateKey is already recorded.',
        );
      }

      final record = AttendanceRecord(
        courseId: courseId,
        dateKey: dateKey,
        status: status,
        createdAt: now,
      );
      final id = await db.insert(
        DatabaseSchema.tableAttendance,
        record.toMap(),
      );
      return record.copyWith(id: id);
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) {
        throw AppDatabaseException(
          'Attendance for this course on $dateKey is already recorded.',
          e,
        );
      }
      throw AppDatabaseException('Failed to save attendance record.', e);
    } catch (e) {
      if (e is AppDatabaseException) rethrow;
      throw AppDatabaseException('Failed to save attendance record.', e);
    }
  }

  Future<void> updateStatus({
    required int recordId,
    required AttendanceStatus status,
  }) async {
    try {
      final db = await _dbHelper.database;
      final count = await db.update(
        DatabaseSchema.tableAttendance,
        {'status': status.dbValue},
        where: 'id = ?',
        whereArgs: [recordId],
      );
      if (count == 0) {
        throw AppDatabaseException('Attendance record not found.');
      }
    } catch (e) {
      if (e is AppDatabaseException) rethrow;
      throw AppDatabaseException('Failed to update attendance status.', e);
    }
  }

  Future<void> deleteRecord(int recordId) async {
    try {
      final db = await _dbHelper.database;
      final count = await db.delete(
        DatabaseSchema.tableAttendance,
        where: 'id = ?',
        whereArgs: [recordId],
      );
      if (count == 0) {
        throw AppDatabaseException('Attendance record not found.');
      }
    } catch (e) {
      if (e is AppDatabaseException) rethrow;
      throw AppDatabaseException('Failed to delete attendance record.', e);
    }
  }
}
