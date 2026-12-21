/// Represents the student profile stored in SQLite.
class Student {
  const Student({
    this.id,
    required this.name,
    required this.rollNumber,
    required this.department,
    required this.semester,
    required this.updatedAt,
  });

  final int? id;
  final String name;
  final String rollNumber;
  final String department;
  final String semester;
  final DateTime updatedAt;

  factory Student.fromMap(Map<String, dynamic> map) {
    return Student(
      id: map['id'] as int?,
      name: map['name'] as String,
      rollNumber: map['roll_number'] as String,
      department: map['department'] as String,
      semester: map['semester'] as String,
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'roll_number': rollNumber,
      'department': department,
      'semester': semester,
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  Student copyWith({
    int? id,
    String? name,
    String? rollNumber,
    String? department,
    String? semester,
    DateTime? updatedAt,
  }) {
    return Student(
      id: id ?? this.id,
      name: name ?? this.name,
      rollNumber: rollNumber ?? this.rollNumber,
      department: department ?? this.department,
      semester: semester ?? this.semester,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
