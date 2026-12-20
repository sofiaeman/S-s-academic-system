import '../models/assignment.dart';
import '../models/attendance.dart';
import '../models/course.dart';
import '../models/examination.dart';
import '../models/semester_result.dart';
import '../models/student.dart';
import 'assignment_service.dart';
import 'attendance_service.dart';
import 'course_service.dart';
import 'examination_service.dart';
import 'gpa_service.dart';
import 'preferences_service.dart';
import 'student_service.dart';

enum WarningSeverity { high, medium }

/// Factual academic alert derived strictly from local database records.
class AcademicWarning {
  const AcademicWarning({
    required this.title,
    required this.detail,
    required this.severity,
  });

  final String title;
  final String detail;
  final WarningSeverity severity;
}

/// Aggregated snapshot displayed on the Academic Progress Dashboard.
class DashboardSummary {
  const DashboardSummary({
    required this.profile,
    required this.totalCourses,
    required this.overallAttendance,
    required this.attendanceThreshold,
    required this.pendingAssignmentsCount,
    required this.overdueAssignmentsCount,
    required this.upcomingExams,
    required this.currentSemesterGpa,
    required this.cumulativeCgpa,
    required this.semesterCount,
    required this.warnings,
  });

  final Student? profile;
  final int totalCourses;
  final AttendanceSummary overallAttendance;
  final double attendanceThreshold;
  final int pendingAssignmentsCount;
  final int overdueAssignmentsCount;
  final List<Examination> upcomingExams;
  final double? currentSemesterGpa;
  final double? cumulativeCgpa;
  final int semesterCount;
  final List<AcademicWarning> warnings;

  bool get hasAnyAcademicData =>
      profile != null ||
      totalCourses > 0 ||
      overallAttendance.hasRecords ||
      upcomingExams.isNotEmpty ||
      semesterCount > 0;
}

/// Loads and aggregates live SQLite academic records for the dashboard.
class DashboardService {
  DashboardService({
    StudentService? studentService,
    CourseService? courseService,
    AttendanceService? attendanceService,
    AssignmentService? assignmentService,
    ExaminationService? examinationService,
    GpaService? gpaService,
    PreferencesService? preferencesService,
  }) : _studentService = studentService ?? StudentService(),
       _courseService = courseService ?? CourseService(),
       _attendanceService = attendanceService ?? AttendanceService(),
       _assignmentService = assignmentService ?? AssignmentService(),
       _examinationService = examinationService ?? ExaminationService(),
       _gpaService = gpaService ?? GpaService(),
       _preferencesService = preferencesService ?? PreferencesService.instance;

  final StudentService _studentService;
  final CourseService _courseService;
  final AttendanceService _attendanceService;
  final AssignmentService _assignmentService;
  final ExaminationService _examinationService;
  final GpaService _gpaService;
  final PreferencesService _preferencesService;

  Future<DashboardSummary> loadDashboard() async {
    final results = await Future.wait([
      _studentService.getProfile(),
      _courseService.getAllCourses(),
      _attendanceService.getSummariesByCourse(),
      _attendanceService.getOverallSummary(),
      _preferencesService.getAttendanceThreshold(),
      _assignmentService.getAllAssignments(),
      _examinationService.getAllExaminations(),
      _gpaService.getSemesterResults(),
    ]);

    final profile = results[0] as Student?;
    final courses = results[1] as List<Course>;
    final courseAttendance = results[2] as Map<int, AttendanceSummary>;
    final overallAttendance = results[3] as AttendanceSummary;
    final threshold = results[4] as double;
    final assignments = results[5] as List<Assignment>;
    final exams = results[6] as List<Examination>;
    final semesters = results[7] as List<SemesterResult>;

    final pendingAssignments = assignments
        .where((a) => !a.isCompleted)
        .toList();
    final overdueAssignments = pendingAssignments
        .where((a) => a.isOverdue())
        .toList();
    final upcomingExams = exams.where((e) => e.isUpcoming()).toList();

    final warnings = buildWarnings(
      courses: courses,
      courseAttendance: courseAttendance,
      threshold: threshold,
      overdueAssignments: overdueAssignments,
      upcomingExams: upcomingExams,
    );

    final double? currentGpa = semesters.isNotEmpty ? semesters.last.gpa : null;
    final double? cumulativeCgpa = semesters.isNotEmpty
        ? GpaService.calculateCumulativeCgpa(semesters)
        : null;

    return DashboardSummary(
      profile: profile,
      totalCourses: courses.length,
      overallAttendance: overallAttendance,
      attendanceThreshold: threshold,
      pendingAssignmentsCount: pendingAssignments.length,
      overdueAssignmentsCount: overdueAssignments.length,
      upcomingExams: upcomingExams,
      currentSemesterGpa: currentGpa,
      cumulativeCgpa: cumulativeCgpa,
      semesterCount: semesters.length,
      warnings: warnings,
    );
  }

  /// Pure warning builder from database records; also used in unit tests.
  static List<AcademicWarning> buildWarnings({
    required List<Course> courses,
    required Map<int, AttendanceSummary> courseAttendance,
    required double threshold,
    required List<Assignment> overdueAssignments,
    required List<Examination> upcomingExams,
    DateTime? now,
  }) {
    final warnings = <AcademicWarning>[];
    final ref = now ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);

    for (final course in courses) {
      final summary = courseAttendance[course.id];
      if (summary != null && summary.isBelowThreshold(threshold)) {
        warnings.add(
          AcademicWarning(
            title: 'Low Attendance: ${course.code}',
            detail:
                '${course.name} is at ${summary.percentage!.toStringAsFixed(1)}% (required ${threshold.toInt()}%).',
            severity: WarningSeverity.high,
          ),
        );
      }
    }

    if (overdueAssignments.isNotEmpty) {
      warnings.add(
        AcademicWarning(
          title:
              '${overdueAssignments.length} Overdue Assignment${overdueAssignments.length == 1 ? '' : 's'}',
          detail: overdueAssignments.take(2).map((a) => a.title).join(', '),
          severity: WarningSeverity.high,
        ),
      );
    }

    final imminentExams = upcomingExams.where((exam) {
      final examDay = DateTime(
        exam.examDate.year,
        exam.examDate.month,
        exam.examDate.day,
      );
      return examDay.difference(today).inDays <= 7;
    }).toList();

    if (imminentExams.isNotEmpty) {
      warnings.add(
        AcademicWarning(
          title:
              '${imminentExams.length} Exam${imminentExams.length == 1 ? '' : 's'} Within 7 Days',
          detail: imminentExams
              .take(2)
              .map((e) => '${e.courseCode ?? ''} ${e.title}'.trim())
              .join(', '),
          severity: WarningSeverity.medium,
        ),
      );
    }

    return warnings;
  }
}
