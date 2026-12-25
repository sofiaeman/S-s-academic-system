import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_widgets.dart';
import '../../models/course.dart';
import '../../models/study_goal.dart';
import '../../services/course_service.dart';
import '../../services/study_goals_service.dart';

class DailyGoalsScreen extends StatefulWidget {
  const DailyGoalsScreen({super.key});
  @override
  State<DailyGoalsScreen> createState() => _DailyGoalsScreenState();
}

class _DailyGoalsScreenState extends State<DailyGoalsScreen> {
  final _courseService = CourseService();
  final _goalsService = StudyGoalsService();
  DateTime _selectedDate = DateTime.now();
  List<Course> _courses = const [];
  List<StudyGoal> _goals = const [];
  List<StudyGoal> _allGoals = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final courses = await _courseService.getAllCourses();
      final selected = await _goalsService.getGoalsForDate(_selectedDate);
      final all = await _goalsService.getAllGoals();
      if (!mounted) return;
      setState(() {
        _courses = courses;
        _goals = selected;
        _allGoals = all;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now().subtract(const Duration(days: 3650)),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
    );
    if (date != null) {
      setState(() => _selectedDate = date);
      await _load();
    }
  }

  Future<void> _openForm([StudyGoal? existing]) async {
    if (_courses.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add a course before creating goals')),
      );
      return;
    }
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _GoalForm(
        courses: _courses,
        service: _goalsService,
        selectedDate: _selectedDate,
        existing: existing,
      ),
    );
    if (saved == true) await _load();
  }

  Future<void> _toggle(StudyGoal goal) async {
    await _goalsService.updateGoal(
      goal.copyWith(isCompleted: !goal.isCompleted, updatedAt: DateTime.now()),
    );
    await _load();
  }

  Future<void> _delete(StudyGoal goal) async {
    final confirmed = await showConfirmDialog(
      context: context,
      title: 'Delete Goal',
      message: 'Delete "${goal.title}"?',
    );
    if (!confirmed) return;
    await _goalsService.deleteGoal(goal.id!);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return EmptyStateView(
        icon: Icons.error_outline_rounded,
        title: 'Unable to Load Goals',
        message: _error!,
        actionLabel: 'Retry',
        onAction: _load,
      );
    }
    final progress = _goalsService.calculateProgress(_goals);
    final currentStreak = _goalsService.calculateCurrentStreak(_allGoals);
    final longestStreak = _goalsService.calculateLongestStreak(_allGoals);
    final dateLabel = DateFormat.yMMMMd().format(_selectedDate);
    final isToday =
        DateTime.now().year == _selectedDate.year &&
        DateTime.now().month == _selectedDate.month &&
        DateTime.now().day == _selectedDate.day;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Daily Study Goals'),
        actions: [
          IconButton(
            onPressed: _pickDate,
            tooltip: 'Change date',
            icon: const Icon(Icons.calendar_month_rounded),
          ),
          IconButton(
            onPressed: () => _openForm(),
            tooltip: 'Add goal',
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          children: [
            Row(
              children: [
                Expanded(
                  child: StatSummaryCard(
                    title: 'Completed',
                    value: '${progress.completed}',
                    icon: Icons.check_circle_outline_rounded,
                    accentColor: AppTheme.successColor,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: StatSummaryCard(
                    title: 'Current Streak',
                    value: '$currentStreak days',
                    icon: Icons.local_fire_department_rounded,
                    accentColor: AppTheme.warningColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SectionHeader(
                    title: isToday ? 'Today - $dateLabel' : dateLabel,
                    actionLabel: '${(progress.percentage * 100).round()}%',
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: progress.percentage,
                      minHeight: 10,
                      backgroundColor: AppTheme.borderColor,
                      color: AppTheme.primaryColor,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '${progress.pending} pending / ${progress.total} total  •  Longest streak: $longestStreak days',
                    style: const TextStyle(color: AppTheme.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            if (_goals.isEmpty)
              EmptyStateView(
                icon: Icons.flag_outlined,
                title: 'No Goals for This Day',
                message: 'Add a specific study goal for $dateLabel.',
                actionLabel: 'Add Goal',
                onAction: () => _openForm(),
              )
            else
              for (final goal in _goals)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: AppCard(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Checkbox(
                          value: goal.isCompleted,
                          onChanged: (_) => _toggle(goal),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  goal.title,
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(
                                        decoration: goal.isCompleted
                                            ? TextDecoration.lineThrough
                                            : null,
                                        color: goal.isCompleted
                                            ? AppTheme.textSecondary
                                            : AppTheme.textPrimary,
                                      ),
                                ),
                                const SizedBox(height: 6),
                                StatusBadge(
                                  label:
                                      _courses
                                          .where(
                                            (course) =>
                                                course.id == goal.courseId,
                                          )
                                          .map((course) => course.name)
                                          .firstOrNull ??
                                      'Subject',
                                  color: AppTheme.secondaryColor,
                                ),
                              ],
                            ),
                          ),
                        ),
                        PopupMenuButton<String>(
                          onSelected: (value) {
                            if (value == 'edit') _openForm(goal);
                            if (value == 'delete') _delete(goal);
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(value: 'edit', child: Text('Edit')),
                            PopupMenuItem(
                              value: 'delete',
                              child: Text('Delete'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class _GoalForm extends StatefulWidget {
  const _GoalForm({
    required this.courses,
    required this.service,
    required this.selectedDate,
    this.existing,
  });
  final List<Course> courses;
  final StudyGoalsService service;
  final DateTime selectedDate;
  final StudyGoal? existing;
  @override
  State<_GoalForm> createState() => _GoalFormState();
}

class _GoalFormState extends State<_GoalForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late int _courseId;
  late DateTime _date;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.existing?.title ?? '');
    _courseId = widget.existing?.courseId ?? widget.courses.first.id!;
    _date = widget.existing?.targetDate ?? widget.selectedDate;
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime.now().subtract(const Duration(days: 3650)),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
    );
    if (date != null) setState(() => _date = date);
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    try {
      final now = DateTime.now();
      final goal = StudyGoal(
        id: widget.existing?.id,
        courseId: _courseId,
        title: _title.text.trim(),
        targetDate: _date,
        isCompleted: widget.existing?.isCompleted ?? false,
        createdAt: widget.existing?.createdAt ?? now,
        updatedAt: now,
      );
      if (widget.existing == null) {
        await widget.service.addGoal(goal);
      } else {
        await widget.service.updateGoal(goal);
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: AppTheme.dangerColor,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottom),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.existing == null ? 'Add Study Goal' : 'Edit Study Goal',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<int>(
                initialValue: _courseId,
                decoration: const InputDecoration(labelText: 'Subject'),
                items: widget.courses
                    .map(
                      (course) => DropdownMenuItem(
                        value: course.id,
                        child: Text(course.name),
                      ),
                    )
                    .toList(),
                onChanged: (value) => setState(() => _courseId = value!),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _title,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Goal Description',
                ),
                validator: (value) => value?.trim().isEmpty == true
                    ? 'Goal title is required'
                    : null,
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: _pickDate,
                child: Text(DateFormat.yMMMMd().format(_date)),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _saving ? null : _submit,
                child: Text(_saving ? 'Saving...' : 'Save Goal'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
