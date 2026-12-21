import 'package:flutter_test/flutter_test.dart';
import 'package:ss_academic_system/models/assignment.dart';
import 'package:ss_academic_system/models/attendance.dart';
import 'package:ss_academic_system/models/course.dart';
import 'package:ss_academic_system/models/examination.dart';
import 'package:ss_academic_system/models/semester_result.dart';
import 'package:ss_academic_system/models/student.dart';
import 'package:ss_academic_system/services/attendance_service.dart';
import 'package:ss_academic_system/services/dashboard_service.dart';
import 'package:ss_academic_system/services/gpa_service.dart';

void main() {
  group('GPA and CGPA calculations', () {
    test('calculates credit-hour weighted semester GPA accurately', () {
      const entries = [
        CourseGradeEntry(
          courseName: 'Algorithms',
          creditHours: 3,
          gradeLetter: 'A',
          gradePoint: 4.0,
        ),
        CourseGradeEntry(
          courseName: 'Operating Systems',
          creditHours: 4,
          gradeLetter: 'B',
          gradePoint: 3.0,
        ),
      ];

      final gpa = GpaService.calculateSemesterGpa(entries);
      // (3*4.0 + 4*3.0) / 7 = 24 / 7 = 3.42857...
      expect(gpa, closeTo(3.4286, 0.0001));
    });

    test('returns 0.0 when no valid credit hours exist', () {
      expect(GpaService.calculateSemesterGpa(const []), 0.0);
    });

    test('calculates cumulative CGPA across completed semesters', () {
      final semesters = [
        SemesterResult(
          id: 1,
          semesterName: 'Semester 1',
          gpa: 3.5,
          creditHours: 15,
          qualityPoints: 52.5,
          updatedAt: DateTime(2026, 1, 1),
        ),
        SemesterResult(
          id: 2,
          semesterName: 'Semester 2',
          gpa: 3.8,
          creditHours: 18,
          qualityPoints: 68.4,
          updatedAt: DateTime(2026, 6, 1),
        ),
      ];

      final cgpa = GpaService.calculateCumulativeCgpa(semesters);
      // (52.5 + 68.4) / 33 = 120.9 / 33 = 3.6636...
      expect(cgpa, closeTo(3.6636, 0.0001));
    });
  });

  group('Attendance calculations and thresholds', () {
    test('calculates percentage strictly from recorded classes', () {
      final summary = AttendanceService.calculateSummary([
        AttendanceRecord(
          courseId: 1,
          dateKey: '2026-12-01',
          status: AttendanceStatus.present,
          createdAt: DateTime(2026, 12, 1),
        ),
        AttendanceRecord(
          courseId: 1,
          dateKey: '2026-12-02',
          status: AttendanceStatus.present,
          createdAt: DateTime(2026, 12, 2),
        ),
        AttendanceRecord(
          courseId: 1,
          dateKey: '2026-12-03',
          status: AttendanceStatus.absent,
          createdAt: DateTime(2026, 12, 3),
        ),
      ]);

      expect(summary.presentCount, 2);
      expect(summary.totalCount, 3);
      expect(summary.percentage, closeTo(66.6667, 0.001));
      expect(summary.isBelowThreshold(75.0), isTrue);
      expect(summary.isBelowThreshold(60.0), isFalse);
    });

    test('returns null percentage when no attendance is recorded', () {
      final summary = AttendanceService.calculateSummary(const []);
      expect(summary.hasRecords, isFalse);
      expect(summary.percentage, isNull);
      expect(summary.isBelowThreshold(75.0), isFalse);
    });
  });

  group('Models and Dashboard warnings', () {
    test('round-trips Student, Course, Assignment, and Examination maps', () {
      final student = Student(
        id: 1,
        name: 'Sofia Eman',
        rollNumber: 'BSCS-01',
        department: 'CS',
        semester: 'Semester 4',
        updatedAt: DateTime(2026, 12, 18),
      );
      expect(Student.fromMap(student.toMap()).rollNumber, 'BSCS-01');

      final course = Course(
        id: 2,
        name: 'Databases',
        code: 'CS-301',
        creditHours: 3,
        semester: 'Semester 4',
        createdAt: DateTime(2026, 12, 18),
      );
      expect(Course.fromMap(course.toMap()).code, 'CS-301');

      final assignment = Assignment(
        id: 3,
        courseId: 2,
        title: 'ER Diagram',
        description: 'Normalize to 3NF',
        dueDate: DateTime(2026, 12, 20),
        isCompleted: false,
        createdAt: DateTime(2026, 12, 18),
      );
      expect(Assignment.fromMap(assignment.toMap()).isCompleted, isFalse);

      final exam = Examination(
        id: 4,
        courseId: 2,
        title: 'Midterm',
        examDate: DateTime(2026, 12, 22),
        maxMarks: 50,
        obtainedMarks: 44,
        createdAt: DateTime(2026, 12, 18),
      );
      final parsedExam = Examination.fromMap(exam.toMap());
      expect(parsedExam.obtainedMarks, 44);
      expect(parsedExam.percentage, closeTo(88.0, 0.001));
    });

    test('builds dashboard warnings for low attendance, overdue tasks, and imminent exams', () {
      final now = DateTime(2026, 12, 18);
      final courses = [
        Course(
          id: 1,
          name: 'Networks',
          code: 'CS-401',
          creditHours: 3,
          semester: 'Semester 4',
          createdAt: now,
        ),
      ];
      final attendance = {
        1: const AttendanceSummary(presentCount: 2, totalCount: 4),
      };
      final overdue = [
        Assignment(
          id: 1,
          courseId: 1,
          title: 'Lab 1',
          description: '',
          dueDate: DateTime(2026, 12, 16),
          isCompleted: false,
          createdAt: now,
        ),
      ];
      final upcomingExams = [
        Examination(
          id: 1,
          courseId: 1,
          title: 'Quiz 2',
          examDate: DateTime(2026, 12, 21),
          maxMarks: 20,
          createdAt: now,
        ),
      ];

      final warnings = DashboardService.buildWarnings(
        courses: courses,
        courseAttendance: attendance,
        threshold: 75.0,
        overdueAssignments: overdue,
        upcomingExams: upcomingExams,
        now: now,
      );

      expect(warnings.length, 3);
      expect(warnings[0].title, contains('CS-401'));
      expect(warnings[1].title, contains('Overdue'));
      expect(warnings[2].title, contains('Within 7 Days'));
    });
  });
}
