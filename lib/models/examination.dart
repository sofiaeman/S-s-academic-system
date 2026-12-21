/// Represents a course examination schedule and optional obtained marks.
class Examination {
  const Examination({
    this.id,
    required this.courseId,
    required this.title,
    required this.examDate,
    required this.maxMarks,
    this.obtainedMarks,
    required this.createdAt,
    this.courseName,
    this.courseCode,
  });

  final int? id;
  final int courseId;
  final String title;
  final DateTime examDate;
  final double maxMarks;
  final double? obtainedMarks;
  final DateTime createdAt;

  // Optional joined display metadata
  final String? courseName;
  final String? courseCode;

  bool get isGraded => obtainedMarks != null;

  double? get percentage =>
      obtainedMarks == null ? null : (obtainedMarks! / maxMarks) * 100.0;

  bool isUpcoming([DateTime? now]) {
    final ref = now ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);
    final day = DateTime(examDate.year, examDate.month, examDate.day);
    return !day.isBefore(today);
  }

  factory Examination.fromMap(Map<String, dynamic> map) {
    return Examination(
      id: map['id'] as int?,
      courseId: map['course_id'] as int,
      title: map['title'] as String,
      examDate: DateTime.parse(map['exam_date'] as String),
      maxMarks: (map['max_marks'] as num).toDouble(),
      obtainedMarks: map['obtained_marks'] == null
          ? null
          : (map['obtained_marks'] as num).toDouble(),
      createdAt: DateTime.parse(map['created_at'] as String),
      courseName: map['course_name'] as String?,
      courseCode: map['course_code'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'course_id': courseId,
      'title': title,
      'exam_date': examDate.toIso8601String(),
      'max_marks': maxMarks,
      'obtained_marks': obtainedMarks,
      'created_at': createdAt.toIso8601String(),
    };
  }

  Examination copyWith({
    int? id,
    int? courseId,
    String? title,
    DateTime? examDate,
    double? maxMarks,
    double? obtainedMarks,
    bool clearObtainedMarks = false,
    DateTime? createdAt,
    String? courseName,
    String? courseCode,
  }) {
    return Examination(
      id: id ?? this.id,
      courseId: courseId ?? this.courseId,
      title: title ?? this.title,
      examDate: examDate ?? this.examDate,
      maxMarks: maxMarks ?? this.maxMarks,
      obtainedMarks: clearObtainedMarks
          ? null
          : (obtainedMarks ?? this.obtainedMarks),
      createdAt: createdAt ?? this.createdAt,
      courseName: courseName ?? this.courseName,
      courseCode: courseCode ?? this.courseCode,
    );
  }
}
