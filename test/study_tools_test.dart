import 'package:flutter_test/flutter_test.dart';
import 'package:ss_academic_system/models/study_goal.dart';
import 'package:ss_academic_system/services/cgpa_prediction_service.dart';
import 'package:ss_academic_system/services/study_goals_service.dart';
import 'package:ss_academic_system/services/study_planner_service.dart';

void main() {
  group('Timetable overlap', () {
    final service = StudyPlannerService();

    test('allows adjacent sessions', () {
      expect(
        service.sessionsOverlap(
          newStart: 600,
          newEnd: 660,
          existingStart: 660,
          existingEnd: 720,
        ),
        isFalse,
      );
    });

    test('detects complete overlap', () {
      expect(
        service.sessionsOverlap(
          newStart: 540,
          newEnd: 720,
          existingStart: 540,
          existingEnd: 720,
        ),
        isTrue,
      );
    });

    test('detects partial overlap', () {
      expect(
        service.sessionsOverlap(
          newStart: 630,
          newEnd: 690,
          existingStart: 600,
          existingEnd: 660,
        ),
        isTrue,
      );
    });

    test('allows non-overlapping sessions', () {
      expect(
        service.sessionsOverlap(
          newStart: 540,
          newEnd: 600,
          existingStart: 600,
          existingEnd: 660,
        ),
        isFalse,
      );
    });
  });

  group('CGPA prediction', () {
    final engine = CgpaPredictionService();
    const subjects = [
      UpcomingSubjectCredits(
        subjectId: 1,
        subjectName: 'Data Structures',
        creditHours: 3,
      ),
      UpcomingSubjectCredits(
        subjectId: 2,
        subjectName: 'Database',
        creditHours: 3,
      ),
    ];

    test('calculates required semester GPA', () {
      final result = engine.calculate(
        currentCgpa: 3.0,
        completedCredits: 60,
        targetCgpa: 3.4,
        subjects: subjects,
      );
      expect(result.requiredGpa, closeTo(7.4000001, 0.001));
    });

    test('detects unreachable and calculates highest possible CGPA', () {
      final result = engine.calculate(
        currentCgpa: 2.5,
        completedCredits: 90,
        targetCgpa: 3.8,
        subjects: subjects,
      );
      expect(result.reachable, isFalse);
      expect(result.highestPossibleCgpa, closeTo(2.59375, 0.001));
    });

    test('calculates weighted GPA and projected CGPA', () {
      final semesterGpa = engine.calculateWeightedGpa(subjects, const {
        1: 4.0,
        2: 3.0,
      });
      expect(semesterGpa, closeTo(3.5, 0.001));
      expect(
        engine.calculateProjectedCgpa(
          currentCgpa: 3.0,
          completedCredits: 60,
          semesterGpa: semesterGpa,
          subjects: subjects,
        ),
        closeTo(3.045454545, 0.001),
      );
    });

    test('suggests only calculated combinations reaching the target', () {
      final suggestions = engine.suggestGradeCombinations(
        currentCgpa: 3.0,
        completedCredits: 60,
        targetCgpa: 3.05,
        subjects: subjects,
      );
      expect(suggestions, isNotEmpty);
      for (final suggestion in suggestions) {
        expect(suggestion.semesterGpa, greaterThanOrEqualTo(2.2));
        expect(suggestion.projectedCgpa, greaterThanOrEqualTo(3.05));
      }
    });

    test('rejects invalid credit values', () {
      expect(
        () => engine.calculate(
          currentCgpa: 3.0,
          completedCredits: 60,
          targetCgpa: 3.2,
          subjects: const [
            UpcomingSubjectCredits(
              subjectId: 1,
              subjectName: 'Invalid',
              creditHours: 0,
            ),
          ],
        ),
        throwsArgumentError,
      );
    });
  });

  group('Daily goals', () {
    final service = StudyGoalsService();
    final today = DateTime(2026, 12, 25);

    StudyGoal goal(DateTime date, bool completed) {
      return StudyGoal(
        courseId: 1,
        title: 'Study',
        targetDate: date,
        isCompleted: completed,
        createdAt: date,
        updatedAt: date,
      );
    }

    test('calculates progress and avoids division by zero', () {
      expect(service.calculateProgress(const []).percentage, 0);
      final progress = service.calculateProgress([
        goal(today, true),
        goal(today, false),
      ]);
      expect(progress.completed, 1);
      expect(progress.pending, 1);
      expect(progress.percentage, 0.5);
    });

    test(
      'preserves current streak if today is missing but yesterday succeeded',
      () {
        final streak = service.calculateCurrentStreak([
          goal(today.subtract(const Duration(days: 1)), true),
        ], today);
        expect(streak, 1);
      },
    );

    test('returns zero for an old successful day', () {
      final streak = service.calculateCurrentStreak([
        goal(today.subtract(const Duration(days: 3)), true),
      ], today);
      expect(streak, 0);
    });

    test('calculates longest consecutive streak', () {
      final longest = service.calculateLongestStreak([
        goal(today.subtract(const Duration(days: 3)), true),
        goal(today.subtract(const Duration(days: 2)), true),
        goal(today.subtract(const Duration(days: 1)), true),
        goal(today, false),
      ]);
      expect(longest, 3);
    });
  });
}
