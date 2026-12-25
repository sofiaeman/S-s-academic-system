class StudySession {
  const StudySession({
    this.id,
    required this.courseId,
    required this.dayOfWeek,
    required this.startMinutes,
    required this.endMinutes,
    this.location,
    required this.createdAt,
  });

  final int? id;
  final int courseId;
  final int dayOfWeek;
  final int startMinutes;
  final int endMinutes;
  final String? location;
  final DateTime createdAt;

  factory StudySession.fromMap(Map<String, dynamic> map) {
    return StudySession(
      id: map['id'] as int?,
      courseId: map['course_id'] as int,
      dayOfWeek: map['day_of_week'] as int,
      startMinutes: map['start_minutes'] as int,
      endMinutes: map['end_minutes'] as int,
      location: map['location'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'course_id': courseId,
      'day_of_week': dayOfWeek,
      'start_minutes': startMinutes,
      'end_minutes': endMinutes,
      'location': location?.trim().isEmpty == true ? null : location?.trim(),
      'created_at': createdAt.toIso8601String(),
    };
  }

  StudySession copyWith({
    int? id,
    int? courseId,
    int? dayOfWeek,
    int? startMinutes,
    int? endMinutes,
    String? location,
    DateTime? createdAt,
  }) {
    return StudySession(
      id: id ?? this.id,
      courseId: courseId ?? this.courseId,
      dayOfWeek: dayOfWeek ?? this.dayOfWeek,
      startMinutes: startMinutes ?? this.startMinutes,
      endMinutes: endMinutes ?? this.endMinutes,
      location: location ?? this.location,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
