import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_widgets.dart';
import '../../models/course.dart';
import '../../services/cgpa_prediction_service.dart';
import '../../services/course_service.dart';

class CgpaPredictionScreen extends StatefulWidget {
  const CgpaPredictionScreen({super.key});
  @override
  State<CgpaPredictionScreen> createState() => _CgpaPredictionScreenState();
}

class _CgpaPredictionScreenState extends State<CgpaPredictionScreen> {
  final _courseService = CourseService();
  final _engine = CgpaPredictionService();
  final _currentCgpa = TextEditingController();
  final _completedCredits = TextEditingController();
  final _targetCgpa = TextEditingController();
  List<Course> _courses = const [];
  final List<_UpcomingRow> _upcoming = [];
  CgpaPrediction? _prediction;
  List<GradeSuggestion> _suggestions = const [];
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadCourses();
  }

  @override
  void dispose() {
    _currentCgpa.dispose();
    _completedCredits.dispose();
    _targetCgpa.dispose();
    for (final row in _upcoming) {
      row.controller.dispose();
    }
    super.dispose();
  }

  Future<void> _loadCourses() async {
    try {
      final courses = await _courseService.getAllCourses();
      if (!mounted) return;
      setState(() {
        _courses = courses;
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

  void _addSubject() {
    if (_courses.isEmpty) {
      setState(() => _error = 'Add courses before selecting upcoming subjects');
      return;
    }
    setState(() {
      _upcoming.add(
        _UpcomingRow(
          courseId: _courses.first.id!,
          controller: TextEditingController(
            text: _courses.first.formattedCreditHours,
          ),
        ),
      );
    });
  }

  void _calculate() {
    setState(() {
      _error = null;
      _prediction = null;
      _suggestions = const [];
    });
    try {
      final current = double.tryParse(_currentCgpa.text.trim());
      final completed = double.tryParse(_completedCredits.text.trim());
      final target = double.tryParse(_targetCgpa.text.trim());
      if (current == null || completed == null || target == null) {
        throw ArgumentError('Enter valid numeric values for all CGPA fields');
      }
      if (_upcoming.isEmpty) {
        throw ArgumentError('Add at least one upcoming subject');
      }
      final subjects = <UpcomingSubjectCredits>[];
      for (final row in _upcoming) {
        final credits = double.tryParse(row.controller.text.trim());
        if (credits == null) {
          throw ArgumentError('Upcoming subject credit hours must be valid');
        }
        final course = _courses
            .where((item) => item.id == row.courseId)
            .firstOrNull;
        if (course == null) {
          throw ArgumentError('A valid upcoming subject is required');
        }
        subjects.add(
          UpcomingSubjectCredits(
            subjectId: course.id!,
            subjectName: course.name,
            creditHours: credits,
          ),
        );
      }
      final prediction = _engine.calculate(
        currentCgpa: current,
        completedCredits: completed,
        targetCgpa: target,
        subjects: subjects,
      );
      final suggestions = _engine.suggestGradeCombinations(
        currentCgpa: current,
        completedCredits: completed,
        targetCgpa: target,
        subjects: subjects,
      );
      setState(() {
        _prediction = prediction;
        _suggestions = suggestions;
      });
    } catch (e) {
      setState(() => _error = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    return Scaffold(
      appBar: AppBar(title: const Text('Target CGPA Prediction')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: [
          AppCard(
            child: Column(
              children: [
                TextFormField(
                  controller: _currentCgpa,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Current CGPA',
                    hintText: 'e.g. 3.20',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _completedCredits,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Completed Credit Hours',
                    hintText: 'e.g. 60',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _targetCgpa,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Target CGPA',
                    hintText: 'e.g. 3.50',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SectionHeader(
            title: 'Upcoming Subjects',
            actionLabel: 'Add Subject',
            onActionTap: _addSubject,
          ),
          const SizedBox(height: 8),
          if (_courses.isEmpty)
            const EmptyStateView(
              icon: Icons.menu_book_outlined,
              title: 'No Subjects Available',
              message: 'Add courses in the Courses tab before making a CGPA prediction.',
            )
          else
            for (var i = 0; i < _upcoming.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: AppCard(
                  padding: const EdgeInsets.all(10),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: DropdownButtonFormField<int>(
                          initialValue: _upcoming[i].courseId,
                          decoration: const InputDecoration(
                            labelText: 'Subject',
                          ),
                          items: _courses
                              .map(
                                (course) => DropdownMenuItem(
                                  value: course.id,
                                  child: Text(
                                    course.name,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (value) =>
                              setState(() => _upcoming[i].courseId = value!),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 2,
                        child: TextField(
                          controller: _upcoming[i].controller,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Credits',
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Remove subject',
                        onPressed: () {
                          setState(() {
                            _upcoming[i].controller.dispose();
                            _upcoming.removeAt(i);
                          });
                        },
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                ),
              ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _calculate,
            child: const Text('Calculate Required GPA'),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            AppCard(
              backgroundColor: AppTheme.dangerColor.withValues(alpha: 0.06),
              borderColor: AppTheme.dangerColor.withValues(alpha: 0.3),
              child: Text(
                _error!,
                style: const TextStyle(
                  color: AppTheme.dangerColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
          if (_prediction != null) ...[
            const SizedBox(height: 16),
            AppCard(
              borderColor: _prediction!.reachable
                  ? AppTheme.successColor.withValues(alpha: 0.5)
                  : AppTheme.dangerColor.withValues(alpha: 0.5),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _prediction!.reachable
                        ? 'Target is achievable'
                        : 'Your target CGPA is not reachable in this semester.',
                    style: TextStyle(
                      color: _prediction!.reachable
                          ? AppTheme.successColor
                          : AppTheme.dangerColor,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Required semester GPA: ${_prediction!.requiredGpa.clamp(0, 4).toStringAsFixed(2)}',
                  ),
                  Text(
                    'Highest possible semester GPA: ${_prediction!.highestPossibleSemesterGpa.toStringAsFixed(2)}',
                  ),
                  Text(
                    'Highest possible cumulative CGPA: ${_prediction!.highestPossibleCgpa.toStringAsFixed(2)}',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const SectionHeader(title: 'Suggested Grade Combinations'),
            const SizedBox(height: 8),
            if (_suggestions.isEmpty)
              const AppCard(
                child: Text(
                  'No calculated combination reaches the target. Review the unreachable result above.',
                ),
              )
            else
              for (final suggestion in _suggestions)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Semester GPA ${suggestion.semesterGpa.toStringAsFixed(2)}  •  Projected CGPA ${suggestion.projectedCgpa.toStringAsFixed(2)}',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final course in _courses)
                              if (suggestion.gradesBySubject.containsKey(
                                course.id,
                              ))
                                StatusBadge(
                                  label:
                                      '${course.code}: ${suggestion.gradesBySubject[course.id]}',
                                  color: AppTheme.secondaryColor,
                                ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
          ],
        ],
      ),
    );
  }
}

class _UpcomingRow {
  _UpcomingRow({required this.courseId, required this.controller});
  int courseId;
  final TextEditingController controller;
}
