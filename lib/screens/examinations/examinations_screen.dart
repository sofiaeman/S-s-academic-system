import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_widgets.dart';
import '../../models/course.dart';
import '../../models/examination.dart';
import '../../services/course_service.dart';
import '../../services/examination_service.dart';

class ExaminationsScreen extends StatefulWidget {
  const ExaminationsScreen({super.key, this.onDataChanged});

  final VoidCallback? onDataChanged;

  @override
  State<ExaminationsScreen> createState() => _ExaminationsScreenState();
}

class _ExaminationsScreenState extends State<ExaminationsScreen> {
  final _service = ExaminationService();
  List<Examination> _examinations = const [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final exams = await _service.getAllExaminations();
      if (!mounted) return;
      setState(() {
        _examinations = exams;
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

  Future<void> _openForm([Examination? existing]) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _ExaminationForm(
        service: _service,
        courseService: CourseService(),
        existing: existing,
      ),
    );
    if (saved == true) await _load();
    if (saved == true) widget.onDataChanged?.call();
  }

  Future<void> _delete(Examination examination) async {
    final confirmed = await showConfirmDialog(
      context: context,
      title: 'Delete Examination',
      message: 'Delete "${examination.title}"?',
    );
    if (!confirmed) return;
    try {
      await _service.deleteExamination(examination.id!);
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
    final upcoming = _examinations.where((item) => item.isUpcoming()).toList();
    final history = _examinations.where((item) => !item.isUpcoming()).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Examinations')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? EmptyStateView(
              icon: Icons.error_outline_rounded,
              title: 'Unable to Load Examinations',
              message: _error!,
              actionLabel: 'Retry',
              onAction: _load,
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                children: [
                  SectionHeader(title: 'Upcoming (${upcoming.length})'),
                  const SizedBox(height: 8),
                  if (upcoming.isEmpty)
                    const AppCard(
                      child: Text('No upcoming examinations scheduled.'),
                    )
                  else
                    ...upcoming.map(_buildCard),
                  const SizedBox(height: 18),
                  SectionHeader(title: 'History (${history.length})'),
                  const SizedBox(height: 8),
                  if (history.isEmpty)
                    const AppCard(child: Text('No examination history yet.'))
                  else
                    ...history.map(_buildCard),
                ],
              ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Examination'),
      ),
    );
  }

  Widget _buildCard(Examination examination) {
    final isUpcoming = examination.isUpcoming();
    final accent = isUpcoming ? AppTheme.primaryColor : AppTheme.textSecondary;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    examination.title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'edit') _openForm(examination);
                    if (value == 'delete') _delete(examination);
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'edit', child: Text('Edit')),
                    PopupMenuItem(value: 'delete', child: Text('Delete')),
                  ],
                ),
              ],
            ),
            Text(
              '${examination.courseCode ?? ''} ${examination.courseName ?? ''}'
                  .trim(),
              style: const TextStyle(color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 8),
            Text(
              'Date: ${DateFormat('d MMM yyyy').format(examination.examDate)}',
              style: TextStyle(color: accent, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text('Maximum marks: ${examination.maxMarks.toStringAsFixed(0)}'),
            if (examination.obtainedMarks != null)
              Text(
                'Obtained: ${examination.obtainedMarks!.toStringAsFixed(1)} '
                '(${examination.percentage!.toStringAsFixed(1)}%)',
              ),
          ],
        ),
      ),
    );
  }
}

class _ExaminationForm extends StatefulWidget {
  const _ExaminationForm({
    required this.service,
    required this.courseService,
    this.existing,
  });

  final ExaminationService service;
  final CourseService courseService;
  final Examination? existing;

  @override
  State<_ExaminationForm> createState() => _ExaminationFormState();
}

class _ExaminationFormState extends State<_ExaminationForm> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _maxMarksController = TextEditingController();
  final _obtainedMarksController = TextEditingController();
  List<Course> _courses = const [];
  int? _courseId;
  DateTime _examDate = DateTime.now();
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    if (widget.existing != null) {
      final exam = widget.existing!;
      _titleController.text = exam.title;
      _maxMarksController.text = exam.maxMarks.toStringAsFixed(0);
      _obtainedMarksController.text =
          exam.obtainedMarks?.toStringAsFixed(1) ?? '';
      _courseId = exam.courseId;
      _examDate = exam.examDate;
    }
    _loadCourses();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _maxMarksController.dispose();
    _obtainedMarksController.dispose();
    super.dispose();
  }

  Future<void> _loadCourses() async {
    final courses = await widget.courseService.getAllCourses();
    if (!mounted) return;
    setState(() {
      _courses = courses;
      if (_courseId == null && courses.isNotEmpty) _courseId = courses.first.id;
    });
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final maxMarks = double.parse(_maxMarksController.text);
    final obtained = _obtainedMarksController.text.trim().isEmpty
        ? null
        : double.tryParse(_obtainedMarksController.text);
    setState(() => _isSaving = true);
    try {
      if (widget.existing == null) {
        await widget.service.addExamination(
          courseId: _courseId!,
          title: _titleController.text,
          examDate: _examDate,
          maxMarks: maxMarks,
          obtainedMarks: obtained,
        );
      } else {
        await widget.service.updateExamination(
          widget.existing!.copyWith(
            courseId: _courseId!,
            title: _titleController.text,
            examDate: _examDate,
            maxMarks: maxMarks,
            obtainedMarks: obtained,
            clearObtainedMarks: obtained == null,
          ),
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: AppTheme.dangerColor,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        MediaQuery.viewInsetsOf(context).bottom + 16,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.existing == null
                    ? 'Add Examination'
                    : 'Edit Examination',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<int>(
                initialValue: _courseId,
                decoration: const InputDecoration(
                  labelText: 'Course',
                  border: OutlineInputBorder(),
                ),
                items: _courses
                    .where((course) => course.id != null)
                    .map(
                      (course) => DropdownMenuItem(
                        value: course.id,
                        child: Text('${course.code} - ${course.name}'),
                      ),
                    )
                    .toList(),
                validator: (_) =>
                    _courses.isEmpty ? 'Add a course first.' : null,
                onChanged: (value) => setState(() => _courseId = value),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Examination name',
                  border: OutlineInputBorder(),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Name is required.'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _maxMarksController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Maximum marks',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  final marks = double.tryParse(value ?? '');
                  return marks == null || marks <= 0
                      ? 'Enter maximum marks greater than zero.'
                      : null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _obtainedMarksController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Obtained marks (optional)',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) return null;
                  final obtained = double.tryParse(value);
                  final max = double.tryParse(_maxMarksController.text);
                  if (obtained == null) return 'Enter a valid number.';
                  if (obtained < 0 || max == null || obtained > max) {
                    return 'Marks must be within 0 and maximum marks.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () async {
                  final date = await showDatePicker(
                    context: context,
                    initialDate: _examDate,
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2100),
                  );
                  if (date != null) setState(() => _examDate = date);
                },
                icon: const Icon(Icons.calendar_today_outlined),
                label: Text(
                  'Exam date: ${DateFormat('d MMM yyyy').format(_examDate)}',
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _isSaving ? null : _save,
                child: Text(_isSaving ? 'Saving...' : 'Save Examination'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
