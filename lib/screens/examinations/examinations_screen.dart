import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_widgets.dart';
import '../../models/course.dart';
import '../../models/examination.dart';
import '../../services/course_service.dart';
import '../../services/examination_service.dart';

/// Examination Management screen: schedules, upcoming tests, and obtained marks.
class ExaminationsScreen extends StatefulWidget {
  const ExaminationsScreen({super.key, this.onDataChanged});

  final VoidCallback? onDataChanged;

  @override
  State<ExaminationsScreen> createState() => _ExaminationsScreenState();
}

class _ExaminationsScreenState extends State<ExaminationsScreen> {
  final _examService = ExaminationService();
  final _courseService = CourseService();

  List<Examination> _exams = const [];
  List<Course> _courses = const [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        _examService.getAllExaminations(),
        _courseService.getAllCourses(),
      ]);
      if (!mounted) return;
      setState(() {
        _exams = results[0] as List<Examination>;
        _courses = results[1] as List<Course>;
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
    if (_courses.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please register a course before adding examinations.'),
        ),
      );
      return;
    }

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _ExaminationFormSheet(
        examService: _examService,
        courses: _courses,
        existingExam: existing,
      ),
    );
    if (saved == true) {
      await _loadData();
      widget.onDataChanged?.call();
    }
  }

  Future<void> _deleteExam(Examination exam) async {
    if (exam.id == null) return;
    final confirmed = await showConfirmDialog(
      context: context,
      title: 'Delete Examination',
      message: 'Remove "${exam.title}" (${exam.courseCode ?? 'Course'})?',
    );
    if (!confirmed) return;

    try {
      await _examService.deleteExamination(exam.id!);
      await _loadData();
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
      appBar: AppBar(title: const Text('Examinations')),
      body: _buildBody(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Exam'),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return EmptyStateView(
        icon: Icons.error_outline_rounded,
        title: 'Unable to Load Examinations',
        message: _error!,
        actionLabel: 'Retry',
        onAction: _loadData,
      );
    }
    if (_courses.isEmpty) {
      return const EmptyStateView(
        icon: Icons.event_note_outlined,
        title: 'No Courses Available',
        message: 'Add courses in the Courses tab first to schedule examinations and record marks.',
      );
    }
    if (_exams.isEmpty) {
      return EmptyStateView(
        icon: Icons.event_note_outlined,
        title: 'No Examinations Scheduled',
        message: 'Add upcoming midterms, finals, or quizzes and record obtained marks once graded.',
        actionLabel: 'Schedule Exam',
        onAction: () => _openForm(),
      );
    }

    final upcoming = _exams.where((e) => e.isUpcoming()).toList();
    final past = _exams.where((e) => !e.isUpcoming()).toList();

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: [
          Row(
            children: [
              Expanded(
                child: StatSummaryCard(
                  title: 'Upcoming Exams',
                  value: '${upcoming.length}',
                  icon: Icons.upcoming_outlined,
                  accentColor: AppTheme.infoColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StatSummaryCard(
                  title: 'Graded',
                  value: '${_exams.where((e) => e.isGraded).length}',
                  icon: Icons.grading_rounded,
                  accentColor: AppTheme.successColor,
                ),
              ),
            ],
          ),
          if (upcoming.isNotEmpty) ...[
            const SizedBox(height: 18),
            const SectionHeader(title: 'Upcoming Examinations'),
            const SizedBox(height: 10),
            for (final exam in upcoming) ...[
              _ExaminationCard(
                exam: exam,
                onEdit: () => _openForm(exam),
                onDelete: () => _deleteExam(exam),
              ),
              const SizedBox(height: 10),
            ],
          ],
          if (past.isNotEmpty) ...[
            const SizedBox(height: 18),
            const SectionHeader(title: 'Past & Completed'),
            const SizedBox(height: 10),
            for (final exam in past) ...[
              _ExaminationCard(
                exam: exam,
                onEdit: () => _openForm(exam),
                onDelete: () => _deleteExam(exam),
              ),
              const SizedBox(height: 10),
            ],
          ],
        ],
      ),
    );
  }
}

class _ExaminationCard extends StatelessWidget {
  const _ExaminationCard({
    required this.exam,
    required this.onEdit,
    required this.onDelete,
  });

  final Examination exam;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  String _formatMark(double value) {
    return value == value.roundToDouble()
        ? value.toInt().toString()
        : value.toStringAsFixed(1);
  }

  @override
  Widget build(BuildContext context) {
    final upcoming = exam.isUpcoming();
    final pct = exam.percentage;

    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: (upcoming ? AppTheme.infoColor : AppTheme.primaryColor)
                  .withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              children: [
                Text(
                  DateFormat('MMM').format(exam.examDate).toUpperCase(),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: upcoming
                        ? AppTheme.infoColor
                        : AppTheme.primaryColor,
                  ),
                ),
                Text(
                  DateFormat('dd').format(exam.examDate),
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: upcoming
                        ? AppTheme.infoColor
                        : AppTheme.primaryColor,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  exam.title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 3),
                Text(
                  '${exam.courseCode ?? ''} • ${exam.courseName ?? ''}',
                  style: Theme.of(context).textTheme.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    StatusBadge(
                      label: 'Max ${_formatMark(exam.maxMarks)}',
                      color: AppTheme.textSecondary,
                    ),
                    if (exam.isGraded)
                      StatusBadge(
                        label:
                            'Scored ${_formatMark(exam.obtainedMarks!)}/${_formatMark(exam.maxMarks)} (${pct!.toStringAsFixed(0)}%)',
                        color: AppTheme.successColor,
                      )
                    else
                      StatusBadge(
                        label: upcoming ? 'Scheduled' : 'Marks Pending',
                        color: upcoming
                            ? AppTheme.infoColor
                            : AppTheme.warningColor,
                      ),
                  ],
                ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            onSelected: (action) {
              if (action == 'edit') {
                onEdit();
              } else if (action == 'delete') {
                onDelete();
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'edit', child: Text('Edit / Marks')),
              PopupMenuItem(
                value: 'delete',
                child: Text(
                  'Delete',
                  style: TextStyle(color: AppTheme.dangerColor),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ExaminationFormSheet extends StatefulWidget {
  const _ExaminationFormSheet({
    required this.examService,
    required this.courses,
    this.existingExam,
  });

  final ExaminationService examService;
  final List<Course> courses;
  final Examination? existingExam;

  @override
  State<_ExaminationFormSheet> createState() => _ExaminationFormSheetState();
}

class _ExaminationFormSheetState extends State<_ExaminationFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _maxMarksController;
  late final TextEditingController _obtainedMarksController;
  late int _selectedCourseId;
  late DateTime _examDate;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingExam;
    _titleController = TextEditingController(text: existing?.title ?? '');
    _maxMarksController = TextEditingController(
      text: existing != null ? existing.maxMarks.toString() : '100',
    );
    _obtainedMarksController = TextEditingController(
      text: existing?.obtainedMarks?.toString() ?? '',
    );
    _selectedCourseId = existing?.courseId ?? widget.courses.first.id!;
    _examDate =
        existing?.examDate ?? DateTime.now().add(const Duration(days: 7));
  }

  @override
  void dispose() {
    _titleController.dispose();
    _maxMarksController.dispose();
    _obtainedMarksController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _examDate,
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 3),
    );
    if (picked != null && mounted) {
      setState(() => _examDate = picked);
    }
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final maxMarks = double.parse(_maxMarksController.text.trim());
    final obtainedRaw = _obtainedMarksController.text.trim();
    final obtainedMarks = obtainedRaw.isEmpty
        ? null
        : double.parse(obtainedRaw);

    setState(() => _isSubmitting = true);
    try {
      if (widget.existingExam == null) {
        await widget.examService.addExamination(
          courseId: _selectedCourseId,
          title: _titleController.text,
          examDate: _examDate,
          maxMarks: maxMarks,
          obtainedMarks: obtainedMarks,
        );
      } else {
        await widget.examService.updateExamination(
          widget.existingExam!.copyWith(
            courseId: _selectedCourseId,
            title: _titleController.text,
            examDate: _examDate,
            maxMarks: maxMarks,
            obtainedMarks: obtainedMarks,
            clearObtainedMarks: obtainedMarks == null,
          ),
        );
      }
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
    final isEditing = widget.existingExam != null;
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
                isEditing ? 'Edit Examination' : 'Schedule Examination',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<int>(
                initialValue: _selectedCourseId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Course'),
                items: widget.courses
                    .map(
                      (c) => DropdownMenuItem<int>(
                        value: c.id,
                        child: Text(
                          '${c.code} — ${c.name}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) setState(() => _selectedCourseId = value);
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _titleController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Exam Title',
                  hintText: 'e.g. Midterm Exam',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Exam title is required';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              InkWell(
                onTap: _pickDate,
                borderRadius: BorderRadius.circular(12),
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Examination Date',
                    prefixIcon: Icon(Icons.event_outlined, size: 18),
                  ),
                  child: Text(DateFormat.yMMMEd().format(_examDate)),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _maxMarksController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Maximum Marks',
                      ),
                      validator: (value) {
                        final parsed = double.tryParse(value?.trim() ?? '');
                        if (parsed == null || parsed <= 0) {
                          return 'Must be > 0';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _obtainedMarksController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Obtained (Optional)',
                      ),
                      validator: (value) {
                        final raw = value?.trim() ?? '';
                        if (raw.isEmpty) return null;
                        final obtained = double.tryParse(raw);
                        final maxMarks = double.tryParse(
                          _maxMarksController.text.trim(),
                        );
                        if (obtained == null || obtained < 0) {
                          return 'Invalid marks';
                        }
                        if (maxMarks != null && obtained > maxMarks) {
                          return 'Exceeds max ($maxMarks)';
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
                      : (isEditing ? 'Update Exam' : 'Save Exam'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
