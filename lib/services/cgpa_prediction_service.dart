import '../core/constants/grade_points.dart';

class UpcomingSubjectCredits {
  const UpcomingSubjectCredits({
    required this.subjectId,
    required this.subjectName,
    required this.creditHours,
  });

  final int subjectId;
  final String subjectName;
  final double creditHours;
}

class GradeSuggestion {
  const GradeSuggestion({
    required this.gradesBySubject,
    required this.semesterGpa,
    required this.projectedCgpa,
  });

  final Map<int, String> gradesBySubject;
  final double semesterGpa;
  final double projectedCgpa;
}

class CgpaPrediction {
  const CgpaPrediction({
    required this.requiredGpa,
    required this.highestPossibleSemesterGpa,
    required this.highestPossibleCgpa,
    required this.reachable,
  });

  final double requiredGpa;
  final double highestPossibleSemesterGpa;
  final double highestPossibleCgpa;
  final bool reachable;
}

class CgpaPredictionService {
  CgpaPrediction calculate({
    required double currentCgpa,
    required double completedCredits,
    required double targetCgpa,
    required List<UpcomingSubjectCredits> subjects,
  }) {
    _validateInputs(
      currentCgpa: currentCgpa,
      completedCredits: completedCredits,
      targetCgpa: targetCgpa,
      subjects: subjects,
    );
    final nextCredits = subjects.fold<double>(
      0,
      (sum, subject) => sum + subject.creditHours,
    );
    final denominator = completedCredits + nextCredits;
    final requiredGpa =
        (targetCgpa * denominator - currentCgpa * completedCredits) /
        nextCredits;
    final highestPossibleSemesterGpa = 4.0;
    final highestPossibleCgpa =
        (currentCgpa * completedCredits + 4.0 * nextCredits) / denominator;

    return CgpaPrediction(
      requiredGpa: requiredGpa,
      highestPossibleSemesterGpa: highestPossibleSemesterGpa,
      highestPossibleCgpa: highestPossibleCgpa,
      reachable: requiredGpa <= 4.0000001 && requiredGpa >= 0,
    );
  }

  double calculateWeightedGpa(
    List<UpcomingSubjectCredits> subjects,
    Map<int, double> gradePoints,
  ) {
    final totalCredits = subjects.fold<double>(
      0,
      (sum, subject) => sum + subject.creditHours,
    );
    if (totalCredits <= 0) return 0;
    var weighted = 0.0;
    for (final subject in subjects) {
      weighted += (gradePoints[subject.subjectId] ?? 0) * subject.creditHours;
    }
    return weighted / totalCredits;
  }

  double calculateProjectedCgpa({
    required double currentCgpa,
    required double completedCredits,
    required double semesterGpa,
    required List<UpcomingSubjectCredits> subjects,
  }) {
    final nextCredits = subjects.fold<double>(
      0,
      (sum, subject) => sum + subject.creditHours,
    );
    final totalCredits = completedCredits + nextCredits;
    if (totalCredits <= 0) return 0;
    return (currentCgpa * completedCredits + semesterGpa * nextCredits) /
        totalCredits;
  }

  List<GradeSuggestion> suggestGradeCombinations({
    required double currentCgpa,
    required double completedCredits,
    required double targetCgpa,
    required List<UpcomingSubjectCredits> subjects,
  }) {
    if (subjects.isEmpty) return const [];
    final prediction = calculate(
      currentCgpa: currentCgpa,
      completedCredits: completedCredits,
      targetCgpa: targetCgpa,
      subjects: subjects,
    );
    if (!prediction.reachable) return const [];

    final gradeEntries = GradePoints.defaultGradePoints.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final suggestions = <GradeSuggestion>[];
    final seen = <String>{};
    var nodeCount = 0;

    void visit(
      int index,
      Map<int, double> points,
      Map<int, String> labels,
      double weightedPoints,
    ) {
      if (suggestions.length >= 12 || nodeCount >= 50000) return;
      nodeCount++;
      if (index == subjects.length) {
        final totalCredits = subjects.fold<double>(
          0,
          (sum, subject) => sum + subject.creditHours,
        );
        final semesterGpa = weightedPoints / totalCredits;
        if (semesterGpa + 0.000001 >= prediction.requiredGpa) {
          final projection = calculateProjectedCgpa(
            currentCgpa: currentCgpa,
            completedCredits: completedCredits,
            semesterGpa: semesterGpa,
            subjects: subjects,
          );
          final key = labels.values.join('|');
          if (!seen.contains(key)) {
            seen.add(key);
            suggestions.add(
              GradeSuggestion(
                gradesBySubject: Map<int, String>.from(labels),
                semesterGpa: semesterGpa,
                projectedCgpa: projection,
              ),
            );
          }
        }
        return;
      }

      final subject = subjects[index];
      for (final entry in gradeEntries) {
        points[subject.subjectId] = entry.value;
        labels[subject.subjectId] = entry.key;
        visit(
          index + 1,
          points,
          labels,
          weightedPoints + entry.value * subject.creditHours,
        );
      }
    }

    visit(0, {}, {}, 0);
    suggestions.sort((a, b) {
      final projected = b.projectedCgpa.compareTo(a.projectedCgpa);
      if (projected != 0) return projected;
      return a.semesterGpa.compareTo(b.semesterGpa);
    });
    return suggestions.take(12).toList();
  }

  void _validateInputs({
    required double currentCgpa,
    required double completedCredits,
    required double targetCgpa,
    required List<UpcomingSubjectCredits> subjects,
  }) {
    if (!currentCgpa.isFinite || currentCgpa < 0 || currentCgpa > 4) {
      throw ArgumentError('Current CGPA must be between 0.00 and 4.00');
    }
    if (!completedCredits.isFinite || completedCredits < 0) {
      throw ArgumentError('Completed credit hours cannot be negative');
    }
    if (!targetCgpa.isFinite || targetCgpa < 0 || targetCgpa > 4) {
      throw ArgumentError('Target CGPA must be between 0.00 and 4.00');
    }
    if (subjects.isEmpty) {
      throw ArgumentError('Add at least one upcoming subject');
    }
    var nextCredits = 0.0;
    for (final subject in subjects) {
      if (subject.subjectId <= 0) {
        throw ArgumentError('A valid upcoming subject is required');
      }
      if (!subject.creditHours.isFinite || subject.creditHours <= 0) {
        throw ArgumentError('Upcoming subject credit hours must be positive');
      }
      nextCredits += subject.creditHours;
    }
    if (nextCredits <= 0) {
      throw ArgumentError(
        'Total upcoming credit hours must be greater than zero',
      );
    }
  }
}
