/// Represents a registered university course.
class Course {
  const Course({
    this.id,
    required this.name,
    required this.code,
    required this.creditHours,
    required this.semester,
    required this.createdAt,
  });

  final int? id;
  final String name;
  final String code;
  final double creditHours;
  final String semester;
  final DateTime createdAt;

  String get formattedCreditHours {
    if (creditHours == creditHours.roundToDouble()) {
      return creditHours.toInt().toString();
    }
    return creditHours.toStringAsFixed(1);
  }

  factory Course.fromMap(Map<String, dynamic> map) {
    return Course(
      id: map['id'] as int?,
      name: map['name'] as String,
      code: map['code'] as String,
      creditHours: (map['credit_hours'] as num).toDouble(),
      semester: map['semester'] as String,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'code': code,
      'credit_hours': creditHours,
      'semester': semester,
      'created_at': createdAt.toIso8601String(),
    };
  }

  Course copyWith({
    int? id,
    String? name,
    String? code,
    double? creditHours,
    String? semester,
    DateTime? createdAt,
  }) {
    return Course(
      id: id ?? this.id,
      name: name ?? this.name,
      code: code ?? this.code,
      creditHours: creditHours ?? this.creditHours,
      semester: semester ?? this.semester,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
