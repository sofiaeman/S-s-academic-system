enum AttendanceStatus {
  present('present', 'Present'),
  absent('absent', 'Absent');

  const AttendanceStatus(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static AttendanceStatus fromDbValue(String value) {
    return value == 'present'
        ? AttendanceStatus.present
        : AttendanceStatus.absent;
  }
}

/// Represents a single daily attendance record for a course.
class AttendanceRecord {
  const AttendanceRecord({
    this.id,
    required this.courseId,
    required this.dateKey,
    required this.status,
    required this.createdAt,
    this.courseName,
    this.courseCode,
  });

  final int? id;
  final int courseId;

  /// Normalized ISO date string (`yyyy-MM-dd`) to enforce one entry per day.
  final String dateKey;
  final AttendanceStatus status;
  final DateTime createdAt;

  // Optional joined display metadata
  final String? courseName;
  final String? courseCode;

  DateTime get date => DateTime.parse(dateKey);

  factory AttendanceRecord.fromMap(Map<String, dynamic> map) {
    return AttendanceRecord(
      id: map['id'] as int?,
      courseId: map['course_id'] as int,
      dateKey: map['date'] as String,
      status: AttendanceStatus.fromDbValue(map['status'] as String),
      createdAt: DateTime.parse(map['created_at'] as String),
      courseName: map['course_name'] as String?,
      courseCode: map['course_code'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'course_id': courseId,
      'date': dateKey,
      'status': status.dbValue,
      'created_at': createdAt.toIso8601String(),
    };
  }

  AttendanceRecord copyWith({
    int? id,
    int? courseId,
    String? dateKey,
    AttendanceStatus? status,
    DateTime? createdAt,
    String? courseName,
    String? courseCode,
  }) {
    return AttendanceRecord(
      id: id ?? this.id,
      courseId: courseId ?? this.courseId,
      dateKey: dateKey ?? this.dateKey,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      courseName: courseName ?? this.courseName,
      courseCode: courseCode ?? this.courseCode,
    );
  }
}

/// Aggregated attendance summary for a single course or overall total.
class AttendanceSummary {
  const AttendanceSummary({
    required this.presentCount,
    required this.totalCount,
  });

  final int presentCount;
  final int totalCount;

  int get absentCount => totalCount - presentCount;

  bool get hasRecords => totalCount > 0;

  double? get percentage =>
      totalCount == 0 ? null : (presentCount / totalCount) * 100.0;

  bool isBelowThreshold(double threshold) {
    final pct = percentage;
    return pct != null && pct < threshold;
  }
}
