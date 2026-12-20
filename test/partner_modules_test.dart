import 'package:flutter_test/flutter_test.dart';
import 'package:ss_academic_system/core/database/database_helper.dart';
import 'package:ss_academic_system/models/assignment.dart';
import 'package:ss_academic_system/models/examination.dart';
import 'package:ss_academic_system/models/semester_result.dart';
import 'package:ss_academic_system/services/assignment_service.dart';
import 'package:ss_academic_system/services/examination_service.dart';
import 'package:ss_academic_system/services/gpa_service.dart';

void main() {
  group('GPA calculations', () {
    test('calculates credit-hour weighted semester GPA', () {
      final entries = [
        const CourseGradeEntry(
          courseName: 'Data Structures',
          creditHours: 3,
          gradeLetter: 'A',
          gradePoint: 4,
        ),
        const CourseGradeEntry(
          courseName: 'Database',
          creditHours: 2,
          gradeLetter: 'B',
          gradePoint: 3,
        ),
      ];

      expect(GpaService.calculateSemesterGpa(entries), closeTo(3.6, 0.001));
    });

    test('returns zero GPA for an empty course list', () {
      expect(GpaService.calculateSemesterGpa(const []), 0);
    });

    test('rejects invalid semester credit hours', () {
      expect(
        () => GpaService.calculateSemesterGpa([
          const CourseGradeEntry(
            courseName: 'Invalid',
            creditHours: 0,
            gradeLetter: 'A',
            gradePoint: 4,
          ),
        ]),
        throwsArgumentError,
      );
    });

    test('calculates CGPA using all semester quality points', () {
      final semesters = [
        SemesterResult(
          semesterName: 'Semester 1',
          gpa: 3.5,
          creditHours: 12,
          qualityPoints: 42,
          updatedAt: DateTime(2026),
        ),
        SemesterResult(
          semesterName: 'Semester 2',
          gpa: 3.0,
          creditHours: 10,
          qualityPoints: 30,
          updatedAt: DateTime(2026),
        ),
      ];

      expect(
        GpaService.calculateCumulativeCgpa(semesters),
        closeTo(72 / 22, 0.001),
      );
    });

    test('returns zero CGPA for no semesters', () {
      expect(GpaService.calculateCumulativeCgpa(const []), 0);
    });
  });

  group('Assignment behavior', () {
    test('detects overdue and due-soon pending assignments', () {
      final now = DateTime(2026, 12, 20);
      final overdue = Assignment(
        courseId: 1,
        title: 'Overdue',
        description: 'Description',
        dueDate: DateTime(2026, 12, 18),
        isCompleted: false,
        createdAt: now,
      );
      final dueSoon = overdue.copyWith(dueDate: DateTime(2026, 12, 22));

      expect(overdue.isOverdue(now), isTrue);
      expect(overdue.isDueSoon(now), isFalse);
      expect(dueSoon.isDueSoon(now), isTrue);
    });

    test('completed assignments are never overdue', () {
      final now = DateTime(2026, 12, 20);
      final assignment = Assignment(
        courseId: 1,
        title: 'Completed',
        description: 'Description',
        dueDate: DateTime(2026, 12, 1),
        isCompleted: true,
        createdAt: now,
      );
      expect(assignment.isOverdue(now), isFalse);
      expect(assignment.isDueSoon(now), isFalse);
    });

    test('rejects missing assignment title', () async {
      final service = AssignmentService();
      expect(
        service.addAssignment(
          courseId: 1,
          title: ' ',
          description: 'Valid',
          dueDate: DateTime(2026),
        ),
        throwsA(isA<AppDatabaseException>()),
      );
    });
  });

  group('Examination behavior', () {
    test('validates upcoming and graded examinations', () {
      final now = DateTime(2026, 12, 20);
      final exam = Examination(
        courseId: 1,
        title: 'Final',
        examDate: DateTime(2026, 12, 25),
        maxMarks: 100,
        obtainedMarks: 85,
        createdAt: now,
      );

      expect(exam.isUpcoming(now), isTrue);
      expect(exam.isGraded, isTrue);
      expect(exam.percentage, closeTo(85, 0.001));
    });

    test('rejects invalid maximum marks', () async {
      final service = ExaminationService();
      expect(
        service.addExamination(
          courseId: 1,
          title: 'Final',
          examDate: DateTime(2026),
          maxMarks: 0,
        ),
        throwsA(isA<AppDatabaseException>()),
      );
    });

    test('rejects obtained marks above the maximum', () async {
      final service = ExaminationService();
      expect(
        service.addExamination(
          courseId: 1,
          title: 'Final',
          examDate: DateTime(2026),
          maxMarks: 100,
          obtainedMarks: 101,
        ),
        throwsA(isA<AppDatabaseException>()),
      );
    });
  });
}
