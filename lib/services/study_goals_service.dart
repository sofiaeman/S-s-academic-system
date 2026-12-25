import '../core/database/database_helper.dart';
import '../core/database/database_schema.dart';
import '../models/study_goal.dart';

class StudyProgress {
  const StudyProgress({required this.total, required this.completed});

  final int total;
  final int completed;
  int get pending => total - completed;
  double get percentage => total == 0 ? 0 : completed / total;
}

class StudyGoalsService {
  Future<List<StudyGoal>> getGoalsForDate(DateTime date) async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(
      DatabaseSchema.tableStudyGoals,
      orderBy: 'is_completed ASC, created_at ASC',
    );
    return rows
        .map(StudyGoal.fromMap)
        .where((goal) => _isSameDate(goal.targetDate, date))
        .toList();
  }

  Future<List<StudyGoal>> getAllGoals() async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(
      DatabaseSchema.tableStudyGoals,
      orderBy: 'target_date DESC',
    );
    return rows.map(StudyGoal.fromMap).toList();
  }

  Future<void> addGoal(StudyGoal goal) async {
    if (goal.courseId <= 0) throw ArgumentError('A valid subject is required');
    if (goal.title.trim().isEmpty) {
      throw ArgumentError('Goal title is required');
    }
    final db = await DatabaseHelper.instance.database;
    await db.insert(DatabaseSchema.tableStudyGoals, goal.toMap());
  }

  Future<void> updateGoal(StudyGoal goal) async {
    if (goal.id == null) throw ArgumentError('Goal ID is required');
    if (goal.title.trim().isEmpty) {
      throw ArgumentError('Goal title is required');
    }
    final db = await DatabaseHelper.instance.database;
    await db.update(
      DatabaseSchema.tableStudyGoals,
      goal.toMap(),
      where: 'id = ?',
      whereArgs: [goal.id],
    );
  }

  Future<void> deleteGoal(int id) async {
    final db = await DatabaseHelper.instance.database;
    await db.delete(
      DatabaseSchema.tableStudyGoals,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  StudyProgress calculateProgress(List<StudyGoal> goals) {
    final completed = goals.where((goal) => goal.isCompleted).length;
    return StudyProgress(total: goals.length, completed: completed);
  }

  int calculateCurrentStreak(List<StudyGoal> goals, [DateTime? today]) {
    final reference = _dateOnly(today ?? DateTime.now());
    final successfulDates = <DateTime>{};
    for (final goal in goals) {
      if (goal.isCompleted) successfulDates.add(_dateOnly(goal.targetDate));
    }
    if (successfulDates.isEmpty) return 0;
    var cursor = successfulDates.contains(reference)
        ? reference
        : reference.subtract(const Duration(days: 1));
    if (!successfulDates.contains(cursor)) return 0;
    var streak = 0;
    while (successfulDates.contains(cursor)) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  int calculateLongestStreak(List<StudyGoal> goals) {
    final successfulDates =
        goals
            .where((goal) => goal.isCompleted)
            .map((goal) => _dateOnly(goal.targetDate))
            .toSet()
            .toList()
          ..sort();
    if (successfulDates.isEmpty) return 0;
    var longest = 1;
    var current = 1;
    for (var i = 1; i < successfulDates.length; i++) {
      if (successfulDates[i].difference(successfulDates[i - 1]).inDays == 1) {
        current++;
        longest = current > longest ? current : longest;
      } else {
        current = 1;
      }
    }
    return longest;
  }

  static DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  static bool _isSameDate(DateTime first, DateTime second) {
    final a = _dateOnly(first);
    final b = _dateOnly(second);
    return a == b;
  }
}
