import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_widgets.dart';
import '../../models/semester_result.dart';
import '../../services/gpa_service.dart';

class GpaScreen extends StatefulWidget {
  const GpaScreen({super.key, this.onDataChanged});

  final VoidCallback? onDataChanged;

  @override
  State<GpaScreen> createState() => _GpaScreenState();
}

class _GpaScreenState extends State<GpaScreen> {
  final _service = GpaService();
  final _semesterController = TextEditingController();
  final List<_GradeRow> _gradeRows = [_GradeRow()];
  Map<String, double> _gradeScale = AppConstants.defaultGradePoints;
  List<SemesterResult> _semesterResults = const [];
  double _currentGpa = 0;
  double _cumulativeCgpa = 0;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _semesterController.dispose();
    for (final row in _gradeRows) {
      row.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final scale = await _service.loadGradeScale();
      final semesters = await _service.getSemesterResults();
      if (!mounted) return;
      setState(() {
        _gradeScale = scale;
        _semesterResults = semesters;
        _cumulativeCgpa = GpaService.calculateCumulativeCgpa(semesters);
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  void _calculate() {
    final entries = <CourseGradeEntry>[];
    for (final row in _gradeRows) {
      final courseName = row.courseController.text.trim();
      final credits = double.tryParse(row.creditController.text);
      if (courseName.isEmpty || credits == null) continue;
      final point = _gradeScale[row.gradeLetter];
      if (point == null) continue;
      entries.add(
        CourseGradeEntry(
          courseName: courseName,
          creditHours: credits,
          gradeLetter: row.gradeLetter,
          gradePoint: point,
        ),
      );
    }
    try {
      setState(() {
        _currentGpa = GpaService.calculateSemesterGpa(entries);
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: AppTheme.dangerColor,
        ),
      );
    }
  }

  Future<void> _saveSemester() async {
    final semesterName = _semesterController.text.trim();
    if (semesterName.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Enter a semester name.')));
      return;
    }
    _calculate();
    var credits = 0.0;
    for (final row in _gradeRows) {
      credits += double.tryParse(row.creditController.text) ?? 0;
    }
    if (credits <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add at least one valid course.')),
      );
      return;
    }
    try {
      await _service.saveSemesterResult(
        semesterName: semesterName,
        gpa: _currentGpa,
        creditHours: credits,
      );
      await _load();
      widget.onDataChanged?.call();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Semester result saved.')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: AppTheme.dangerColor,
        ),
      );
    }
  }

  Future<void> _deleteSemester(SemesterResult result) async {
    final confirmed = await showConfirmDialog(
      context: context,
      title: 'Delete Semester',
      message: 'Delete the saved result for "${result.semesterName}"?',
    );
    if (!confirmed) return;
    try {
      await _service.deleteSemesterResult(result.id!);
      await _load();
      widget.onDataChanged?.call();
    } catch (e) {
      if (!mounted) return;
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
    return Scaffold(
      appBar: AppBar(title: const Text('GPA & CGPA')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? EmptyStateView(
              icon: Icons.error_outline_rounded,
              title: 'Unable to Load GPA Data',
              message: _error!,
              actionLabel: 'Retry',
              onAction: _load,
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: StatSummaryCard(
                          title: 'Semester GPA',
                          value: _currentGpa.toStringAsFixed(2),
                          icon: Icons.school_outlined,
                          accentColor: AppTheme.primaryColor,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: StatSummaryCard(
                          title: 'Overall CGPA',
                          value: _cumulativeCgpa.toStringAsFixed(2),
                          icon: Icons.auto_graph_rounded,
                          accentColor: AppTheme.successColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Semester GPA Calculator',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _semesterController,
                    decoration: const InputDecoration(
                      labelText: 'Semester name',
                      hintText: 'Example: Semester 1',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ..._gradeRows.asMap().entries.map((entry) {
                    final index = entry.key;
                    final row = entry.value;
                    return Padding(
                      key: ValueKey(row),
                      padding: const EdgeInsets.only(bottom: 10),
                      child: AppCard(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          children: [
                            TextField(
                              controller: row.courseController,
                              decoration: InputDecoration(
                                labelText: 'Course ${index + 1}',
                                border: const OutlineInputBorder(),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: row.creditController,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                          decimal: true,
                                        ),
                                    decoration: const InputDecoration(
                                      labelText: 'Credit hours',
                                      border: OutlineInputBorder(),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: DropdownButtonFormField<String>(
                                    initialValue: row.gradeLetter,
                                    decoration: const InputDecoration(
                                      labelText: 'Grade',
                                      border: OutlineInputBorder(),
                                    ),
                                    items: _gradeScale.keys
                                        .map(
                                          (grade) => DropdownMenuItem(
                                            value: grade,
                                            child: Text(
                                              '$grade (${_gradeScale[grade]!.toStringAsFixed(2)})',
                                            ),
                                          ),
                                        )
                                        .toList(),
                                    onChanged: (value) {
                                      if (value != null) {
                                        setState(() => row.gradeLetter = value);
                                      }
                                    },
                                  ),
                                ),
                                if (_gradeRows.length > 1)
                                  IconButton(
                                    tooltip: 'Remove course',
                                    onPressed: () {
                                      setState(() {
                                        _gradeRows.remove(row);
                                        row.dispose();
                                      });
                                    },
                                    icon: const Icon(
                                      Icons.remove_circle_outline,
                                      color: AppTheme.dangerColor,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                  OutlinedButton.icon(
                    onPressed: () =>
                        setState(() => _gradeRows.add(_GradeRow())),
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Add Course'),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _calculate,
                          child: const Text('Calculate GPA'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton(
                          onPressed: _saveSemester,
                          child: const Text('Save Semester'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  SectionHeader(title: 'Semester History'),
                  const SizedBox(height: 8),
                  if (_semesterResults.isEmpty)
                    const AppCard(
                      child: Text('No semester GPA records saved yet.'),
                    )
                  else
                    ..._semesterResults.map(
                      (result) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: AppCard(
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      result.semesterName,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium,
                                    ),
                                    Text(
                                      'GPA ${result.gpa.toStringAsFixed(2)} '
                                      '• ${result.creditHours.toStringAsFixed(1)} credits',
                                      style: const TextStyle(
                                        color: AppTheme.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: 'Delete semester',
                                onPressed: () => _deleteSemester(result),
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  color: AppTheme.dangerColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}

class _GradeRow {
  _GradeRow();

  final TextEditingController courseController = TextEditingController();
  final TextEditingController creditController = TextEditingController();
  String gradeLetter = 'A';

  void dispose() {
    courseController.dispose();
    creditController.dispose();
  }
}
