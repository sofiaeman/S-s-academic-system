import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_widgets.dart';
import '../../models/course.dart';
import '../../models/semester_result.dart';
import '../../services/course_service.dart';
import '../../services/gpa_service.dart';
import '../../services/preferences_service.dart';

/// GPA & CGPA Calculator screen with interactive semester GPA builder,
/// persistent semester records, cumulative CGPA, and configurable grade scale.
class GpaScreen extends StatefulWidget {
  const GpaScreen({super.key, this.onDataChanged});

  final VoidCallback? onDataChanged;

  @override
  State<GpaScreen> createState() => _GpaScreenState();
}

class _GpaScreenState extends State<GpaScreen> {
  final _gpaService = GpaService();
  final _courseService = CourseService();
  final _preferencesService = PreferencesService.instance;

  List<SemesterResult> _semesters = const [];
  List<Course> _registeredCourses = const [];
  Map<String, double> _gradeScale = Map.from(AppConstants.defaultGradePoints);

  final List<_EditableCourseGrade> _calculatorRows = [];
  final _calcSemesterController = TextEditingController(
    text: 'Current Semester',
  );

  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _calcSemesterController.dispose();
    for (final row in _calculatorRows) {
      row.dispose();
    }
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        _gpaService.getSemesterResults(),
        _courseService.getAllCourses(),
        _preferencesService.getGradeScale(),
      ]);
      if (!mounted) return;
      final semesters = results[0] as List<SemesterResult>;
      final courses = results[1] as List<Course>;
      final scale = results[2] as Map<String, double>;

      if (_calculatorRows.isEmpty) {
        if (courses.isNotEmpty) {
          final firstSemester = courses.first.semester;
          _calcSemesterController.text = firstSemester;
          for (final course in courses.where(
            (c) => c.semester == firstSemester,
          )) {
            _calculatorRows.add(
              _EditableCourseGrade(
                name: '${course.code} ${course.name}',
                credits: course.formattedCreditHours,
                grade: scale.keys.first,
              ),
            );
          }
        }
        if (_calculatorRows.isEmpty) {
          _calculatorRows.add(
            _EditableCourseGrade(
              name: '',
              credits: '3',
              grade: scale.keys.first,
            ),
          );
        }
      }

      setState(() {
        _semesters = semesters;
        _registeredCourses = courses;
        _gradeScale = scale;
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

  List<CourseGradeEntry> get _validCalculatorEntries {
    final entries = <CourseGradeEntry>[];
    for (final row in _calculatorRows) {
      final credits = double.tryParse(row.creditsController.text.trim());
      if (credits == null || credits <= 0) continue;
      final point = _gradeScale[row.selectedGrade] ?? 0.0;
      entries.add(
        CourseGradeEntry(
          courseName: row.nameController.text.trim().isEmpty
              ? 'Course'
              : row.nameController.text.trim(),
          creditHours: credits,
          gradeLetter: row.selectedGrade,
          gradePoint: point,
        ),
      );
    }
    return entries;
  }

  double get _calculatedSemesterGpa =>
      GpaService.calculateSemesterGpa(_validCalculatorEntries);

  double get _calculatedSemesterCredits =>
      _validCalculatorEntries.fold(0.0, (sum, e) => sum + e.creditHours);

  double get _cumulativeCgpa => GpaService.calculateCumulativeCgpa(_semesters);

  double get _totalCompletedCredits =>
      _semesters.fold(0.0, (sum, s) => sum + s.creditHours);

  double get _maxGradePoint => _gradeScale.values.isEmpty
      ? 4.0
      : _gradeScale.values.reduce((a, b) => a > b ? a : b);

  void _addCalculatorRow() {
    setState(() {
      _calculatorRows.add(
        _EditableCourseGrade(
          name: '',
          credits: '3',
          grade: _gradeScale.keys.first,
        ),
      );
    });
  }

  void _removeCalculatorRow(int index) {
    if (_calculatorRows.length <= 1) return;
    setState(() {
      final removed = _calculatorRows.removeAt(index);
      removed.dispose();
    });
  }

  void _loadRegisteredCoursesIntoCalculator() {
    if (_registeredCourses.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No registered courses found.')),
      );
      return;
    }
    setState(() {
      for (final row in _calculatorRows) {
        row.dispose();
      }
      _calculatorRows.clear();
      _calcSemesterController.text = _registeredCourses.first.semester;
      for (final course in _registeredCourses) {
        _calculatorRows.add(
          _EditableCourseGrade(
            name: '${course.code} ${course.name}',
            credits: course.formattedCreditHours,
            grade: _gradeScale.keys.first,
          ),
        );
      }
    });
  }

  Future<void> _saveCalculatedSemester() async {
    final semesterName = _calcSemesterController.text.trim();
    final credits = _calculatedSemesterCredits;
    final gpa = _calculatedSemesterGpa;

    if (semesterName.isEmpty) {
      _showError('Please enter a semester name before saving.');
      return;
    }
    if (credits <= 0) {
      _showError('Enter at least one course with valid credit hours.');
      return;
    }

    try {
      await _gpaService.saveSemesterResult(
        semesterName: semesterName,
        gpa: gpa,
        creditHours: credits,
      );
      if (!mounted) return;
      await _loadData();
      widget.onDataChanged?.call();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Saved $semesterName (GPA ${gpa.toStringAsFixed(2)}).'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      _showError(e.toString());
    }
  }

  Future<void> _openSemesterRecordForm([SemesterResult? existing]) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _SemesterResultSheet(
        gpaService: _gpaService,
        maxGradePoint: _maxGradePoint,
        existing: existing,
      ),
    );
    if (saved == true) {
      await _loadData();
      widget.onDataChanged?.call();
    }
  }

  Future<void> _deleteSemester(SemesterResult sem) async {
    if (sem.id == null) return;
    final confirmed = await showConfirmDialog(
      context: context,
      title: 'Delete Semester Record',
      message: 'Remove "${sem.semesterName}" from CGPA records?',
    );
    if (!confirmed) return;

    try {
      await _gpaService.deleteSemesterResult(sem.id!);
      await _loadData();
      widget.onDataChanged?.call();
    } catch (e) {
      if (!mounted) return;
      _showError(e.toString());
    }
  }

  Future<void> _openGradeScaleDialog() async {
    final updated = await showDialog<Map<String, double>>(
      context: context,
      builder: (_) => _GradeScaleDialog(initialScale: _gradeScale),
    );
    if (updated != null) {
      await _preferencesService.setGradeScale(updated);
      if (!mounted) return;
      setState(() {
        _gradeScale = updated;
        for (final row in _calculatorRows) {
          if (!updated.containsKey(row.selectedGrade)) {
            row.selectedGrade = updated.keys.first;
          }
        }
      });
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppTheme.dangerColor),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('GPA & CGPA Calculator'),
        actions: [
          IconButton(
            tooltip: 'Configure Grade Scale',
            icon: const Icon(Icons.tune_rounded),
            onPressed: _openGradeScaleDialog,
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return EmptyStateView(
        icon: Icons.error_outline_rounded,
        title: 'Unable to Load GPA Data',
        message: _error!,
        actionLabel: 'Retry',
        onAction: _loadData,
      );
    }

    final latestGpa = _semesters.isNotEmpty ? _semesters.last.gpa : 0.0;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              child: StatSummaryCard(
                title: 'Cumulative CGPA',
                value: _semesters.isEmpty
                    ? '--'
                    : _cumulativeCgpa.toStringAsFixed(2),
                subtitle:
                    '${_totalCompletedCredits.toStringAsFixed(1)} total credits',
                icon: Icons.school_rounded,
                accentColor: AppTheme.primaryColor,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: StatSummaryCard(
                title: 'Latest Semester',
                value: _semesters.isEmpty ? '--' : latestGpa.toStringAsFixed(2),
                subtitle: _semesters.isEmpty
                    ? 'No saved semesters'
                    : _semesters.last.semesterName,
                icon: Icons.analytics_outlined,
                accentColor: AppTheme.secondaryColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        SectionHeader(
          title: 'Semester GPA Calculator',
          actionLabel: 'Load Courses',
          onActionTap: _loadRegisteredCoursesIntoCalculator,
        ),
        const SizedBox(height: 10),
        AppCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _calcSemesterController,
                decoration: const InputDecoration(
                  labelText: 'Semester Name',
                  hintText: 'e.g. Semester 4',
                ),
              ),
              const SizedBox(height: 14),
              for (var i = 0; i < _calculatorRows.length; i++) ...[
                _GradeRowInput(
                  row: _calculatorRows[i],
                  gradeScale: _gradeScale,
                  canDelete: _calculatorRows.length > 1,
                  onChanged: () => setState(() {}),
                  onRemove: () => _removeCalculatorRow(i),
                ),
                const SizedBox(height: 10),
              ],
              Row(
                children: [
                  TextButton.icon(
                    onPressed: _addCalculatorRow,
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Add Course Row'),
                  ),
                  const Spacer(),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'GPA: ${_calculatedSemesterGpa.toStringAsFixed(2)}',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              color: AppTheme.primaryColor,
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      Text(
                        'Credits: ${_calculatedSemesterCredits.toStringAsFixed(1)}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _saveCalculatedSemester,
                icon: const Icon(Icons.save_outlined),
                label: const Text('Save Semester Result'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        SectionHeader(
          title: 'Saved Semester Records (${_semesters.length})',
          actionLabel: 'Add Manually',
          onActionTap: () => _openSemesterRecordForm(),
        ),
        const SizedBox(height: 10),
        if (_semesters.isEmpty)
          AppCard(
            child: Text(
              'No semester results saved yet. Calculate a semester above or tap "Add Manually" to enter past semesters for cumulative CGPA.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          )
        else
          for (final sem in _semesters) ...[
            AppCard(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      sem.gpa.toStringAsFixed(2),
                      style: const TextStyle(
                        color: AppTheme.primaryColor,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          sem.semesterName,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${sem.creditHours.toStringAsFixed(1)} credits • ${sem.qualityPoints.toStringAsFixed(2)} quality points',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Edit',
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () => _openSemesterRecordForm(sem),
                  ),
                  IconButton(
                    tooltip: 'Delete',
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      color: AppTheme.dangerColor,
                    ),
                    onPressed: () => _deleteSemester(sem),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
      ],
    );
  }
}

class _EditableCourseGrade {
  _EditableCourseGrade({
    required String name,
    required String credits,
    required String grade,
  }) : nameController = TextEditingController(text: name),
       creditsController = TextEditingController(text: credits),
       selectedGrade = grade;

  final TextEditingController nameController;
  final TextEditingController creditsController;
  String selectedGrade;

  void dispose() {
    nameController.dispose();
    creditsController.dispose();
  }
}

class _GradeRowInput extends StatelessWidget {
  const _GradeRowInput({
    required this.row,
    required this.gradeScale,
    required this.canDelete,
    required this.onChanged,
    required this.onRemove,
  });

  final _EditableCourseGrade row;
  final Map<String, double> gradeScale;
  final bool canDelete;
  final VoidCallback onChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          flex: 4,
          child: TextField(
            controller: row.nameController,
            decoration: const InputDecoration(
              labelText: 'Course',
              isDense: true,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 2,
          child: TextField(
            controller: row.creditsController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => onChanged(),
            decoration: const InputDecoration(labelText: 'Cr', isDense: true),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 3,
          child: DropdownButtonFormField<String>(
            initialValue: row.selectedGrade,
            isDense: true,
            decoration: const InputDecoration(
              labelText: 'Grade',
              isDense: true,
            ),
            items: gradeScale.entries
                .map(
                  (e) => DropdownMenuItem<String>(
                    value: e.key,
                    child: Text('${e.key} (${e.value.toStringAsFixed(1)})'),
                  ),
                )
                .toList(),
            onChanged: (value) {
              if (value != null) {
                row.selectedGrade = value;
                onChanged();
              }
            },
          ),
        ),
        if (canDelete)
          IconButton(
            tooltip: 'Remove row',
            icon: const Icon(Icons.close_rounded, size: 18),
            onPressed: onRemove,
          ),
      ],
    );
  }
}

class _SemesterResultSheet extends StatefulWidget {
  const _SemesterResultSheet({
    required this.gpaService,
    required this.maxGradePoint,
    this.existing,
  });

  final GpaService gpaService;
  final double maxGradePoint;
  final SemesterResult? existing;

  @override
  State<_SemesterResultSheet> createState() => _SemesterResultSheetState();
}

class _SemesterResultSheetState extends State<_SemesterResultSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _gpaController;
  late final TextEditingController _creditsController;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameController = TextEditingController(text: e?.semesterName ?? '');
    _gpaController = TextEditingController(
      text: e != null ? e.gpa.toStringAsFixed(2) : '',
    );
    _creditsController = TextEditingController(
      text: e != null ? e.creditHours.toString() : '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _gpaController.dispose();
    _creditsController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _isSubmitting = true);

    try {
      await widget.gpaService.saveSemesterResult(
        existingId: widget.existing?.id,
        semesterName: _nameController.text,
        gpa: double.parse(_gpaController.text.trim()),
        creditHours: double.parse(_creditsController.text.trim()),
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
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
    final isEditing = widget.existing != null;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                isEditing ? 'Edit Semester Result' : 'Add Semester Result',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Semester Name',
                  hintText: 'e.g. Semester 1',
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Semester name required'
                    : null,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _gpaController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: 'Semester GPA',
                        hintText:
                            '0.00 - ${widget.maxGradePoint.toStringAsFixed(2)}',
                      ),
                      validator: (v) {
                        final val = double.tryParse(v?.trim() ?? '');
                        if (val == null ||
                            val < 0 ||
                            val > widget.maxGradePoint) {
                          return '0 - ${widget.maxGradePoint.toStringAsFixed(2)}';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _creditsController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Credit Hours',
                        hintText: 'e.g. 15',
                      ),
                      validator: (v) {
                        final val = double.tryParse(v?.trim() ?? '');
                        if (val == null || val <= 0) {
                          return 'Must be > 0';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _isSubmitting ? null : _submit,
                child: Text(
                  _isSubmitting
                      ? 'Saving...'
                      : (isEditing ? 'Update Result' : 'Save Result'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GradeScaleDialog extends StatefulWidget {
  const _GradeScaleDialog({required this.initialScale});

  final Map<String, double> initialScale;

  @override
  State<_GradeScaleDialog> createState() => _GradeScaleDialogState();
}

class _GradeScaleDialogState extends State<_GradeScaleDialog> {
  late final Map<String, TextEditingController> _controllers;

  @override
  void initState() {
    super.initState();
    _controllers = {
      for (final entry in widget.initialScale.entries)
        entry.key: TextEditingController(text: entry.value.toStringAsFixed(2)),
    };
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _resetDefaults() {
    for (final entry in AppConstants.defaultGradePoints.entries) {
      _controllers[entry.key]?.text = entry.value.toStringAsFixed(2);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Grade Point Scale'),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final entry in _controllers.entries)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 48,
                        child: Text(
                          entry.key,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      Expanded(
                        child: TextField(
                          controller: entry.value,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(isDense: true),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _resetDefaults,
          child: const Text('Reset Default'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            final updated = <String, double>{};
            for (final entry in _controllers.entries) {
              final parsed = double.tryParse(entry.value.text.trim());
              if (parsed == null || parsed < 0) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Invalid grade point for ${entry.key}.'),
                    backgroundColor: AppTheme.dangerColor,
                  ),
                );
                return;
              }
              updated[entry.key] = parsed;
            }
            Navigator.of(context).pop(updated);
          },
          child: const Text('Apply'),
        ),
      ],
    );
  }
}
