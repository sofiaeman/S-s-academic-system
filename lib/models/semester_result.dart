/// Represents a completed or recorded semester GPA entry used for CGPA.
class SemesterResult {
  const SemesterResult({
    this.id,
    required this.semesterName,
    required this.gpa,
    required this.creditHours,
    required this.qualityPoints,
    required this.updatedAt,
  });

  final int? id;
  final String semesterName;
  final double gpa;
  final double creditHours;
  final double qualityPoints;
  final DateTime updatedAt;

  factory SemesterResult.fromMap(Map<String, dynamic> map) {
    return SemesterResult(
      id: map['id'] as int?,
      semesterName: map['semester_name'] as String,
      gpa: (map['gpa'] as num).toDouble(),
      creditHours: (map['credit_hours'] as num).toDouble(),
      qualityPoints: (map['quality_points'] as num).toDouble(),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'semester_name': semesterName,
      'gpa': gpa,
      'credit_hours': creditHours,
      'quality_points': qualityPoints,
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  SemesterResult copyWith({
    int? id,
    String? semesterName,
    double? gpa,
    double? creditHours,
    double? qualityPoints,
    DateTime? updatedAt,
  }) {
    return SemesterResult(
      id: id ?? this.id,
      semesterName: semesterName ?? this.semesterName,
      gpa: gpa ?? this.gpa,
      creditHours: creditHours ?? this.creditHours,
      qualityPoints: qualityPoints ?? this.qualityPoints,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

/// Course-grade entry used in the interactive Semester GPA Calculator.
class CourseGradeEntry {
  const CourseGradeEntry({
    required this.courseName,
    required this.creditHours,
    required this.gradeLetter,
    required this.gradePoint,
  });

  final String courseName;
  final double creditHours;
  final String gradeLetter;
  final double gradePoint;

  double get qualityPoints => creditHours * gradePoint;
}
