import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_widgets.dart';
import '../../models/assignment.dart';
import '../../models/course.dart';
import '../../services/assignment_service.dart';
import '../../services/course_service.dart';
import '../examinations/examinations_screen.dart';
import '../gpa/gpa_screen.dart';

class AssignmentsScreen extends StatefulWidget {
  const AssignmentsScreen({super.key, this.refreshSignal, this.onDataChanged});

  final ValueNotifier<int>? refreshSignal;
  final VoidCallback? onDataChanged;

  @override
  State<AssignmentsScreen> createState() => _AssignmentsScreenState();
}

class _AssignmentsScreenState extends State<AssignmentsScreen> {
  final _assignmentService = AssignmentService();
  final _courseService = CourseService();
  List<Assignment> _assignments = const [];
  bool _isLoading = true;
  String? _error;
  String _filter = 'All';

  @override
  void initState() {
    super.initState();
    widget.refreshSignal?.addListener(_loadAssignments);
    _loadAssignments();
  }

  @override
  void didUpdateWidget(covariant AssignmentsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshSignal != widget.refreshSignal) {
      oldWidget.refreshSignal?.removeListener(_loadAssignments);
      widget.refreshSignal?.addListener(_loadAssignments);
    }
  }

  @override
  void dispose() {
    widget.refreshSignal?.removeListener(_loadAssignments);
    super.dispose();
  }

  Future<void> _loadAssignments() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final assignments = await _assignmentService.getAllAssignments();
      if (!mounted) return;
      setState(() {
        _assignments = assignments;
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

  List<Assignment> get _filteredAssignments {
    if (_filter == 'Pending') {
      return _assignments.where((item) => !item.isCompleted).toList();
    }
    if (_filter == 'Completed') {
      return _assignments.where((item) => item.isCompleted).toList();
    }
    return _assignments;
  }

  Future<void> _openForm([Assignment? existing]) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _AssignmentFormSheet(
        assignmentService: _assignmentService,
        courseService: _courseService,
        existing: existing,
      ),
    );
    if (saved == true) {
      await _loadAssignments();
      widget.onDataChanged?.call();
    }
  }

  Future<void> _toggleCompleted(Assignment assignment) async {
    try {
      await _assignmentService.setCompleted(
        assignment: assignment,
        isCompleted: !assignment.isCompleted,
      );
      await _loadAssignments();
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

  Future<void> _deleteAssignment(Assignment assignment) async {
    final confirmed = await showConfirmDialog(
      context: context,
      title: 'Delete Assignment',
      message: 'Delete "${assignment.title}"?',
    );
    if (!confirmed) return;
    try {
      await _assignmentService.deleteAssignment(assignment.id!);
      await _loadAssignments();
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
    final pending = _assignments.where((item) => !item.isCompleted).length;
    final completed = _assignments.length - pending;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Assignments'),
        actions: [
          IconButton(
            tooltip: 'Examinations',
            icon: const Icon(Icons.quiz_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const ExaminationsScreen()),
            ),
          ),
          IconButton(
            tooltip: 'GPA and CGPA',
            icon: const Icon(Icons.calculate_outlined),
            onPressed: () =>
                Navigator.of(context)
                    .push(MaterialPageRoute(builder: (_) => const GpaScreen())),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? EmptyStateView(
              icon: Icons.error_outline_rounded,
              title: 'Unable to Load Assignments',
              message: _error!,
              actionLabel: 'Retry',
              onAction: _loadAssignments,
            )
          : RefreshIndicator(
              onRefresh: _loadAssignments,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: StatSummaryCard(
                          title: 'Pending',
                          value: '$pending',
                          icon: Icons.pending_actions_rounded,
                          accentColor: AppTheme.warningColor,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: StatSummaryCard(
                          title: 'Completed',
                          value: '$completed',
                          icon: Icons.check_circle_outline_rounded,
                          accentColor: AppTheme.successColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'All', label: Text('All')),
                      ButtonSegment(value: 'Pending', label: Text('Pending')),
                      ButtonSegment(
                        value: 'Completed',
                        label: Text('Completed'),
                      ),
                    ],
                    selected: {_filter},
                    onSelectionChanged: (values) =>
                        setState(() => _filter = values.first),
                  ),
                  const SizedBox(height: 12),
                  if (_filteredAssignments.isEmpty)
                    EmptyStateView(
                      icon: Icons.assignment_outlined,
                      title: 'No $_filter Assignments',
                      message:
                          'Create an assignment or change the current filter.',
                      actionLabel: 'Add Assignment',
                      onAction: () => _openForm(),
                    )
                  else
                    ..._filteredAssignments.map(_buildAssignmentCard),
                ],
              ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Assignment'),
      ),
    );
  }

  Widget _buildAssignmentCard(Assignment assignment) {
    final accent = assignment.isCompleted
        ? AppTheme.successColor
        : assignment.isOverdue()
        ? AppTheme.dangerColor
        : assignment.isDueSoon()
        ? AppTheme.warningColor
        : AppTheme.primaryColor;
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
                    assignment.title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'edit') {
                      _openForm(assignment);
                    }
                    if (value == 'delete') {
                      _deleteAssignment(assignment);
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'edit', child: Text('Edit')),
                    PopupMenuItem(value: 'delete', child: Text('Delete')),
                  ],
                ),
              ],
            ),
            Text(
              '${assignment.courseCode ?? ''} ${assignment.courseName ?? ''}'
                  .trim(),
              style: const TextStyle(color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 8),
            Text(assignment.description),
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(Icons.calendar_today_outlined, size: 16, color: accent),
                const SizedBox(width: 6),
                Text(
                  'Due ${DateFormat('d MMM yyyy').format(assignment.dueDate)}',
                  style: TextStyle(color: accent, fontWeight: FontWeight.w700),
                ),
              ],
            ),
            const SizedBox(height: 10),
            FilledButton.tonalIcon(
              onPressed: () => _toggleCompleted(assignment),
              icon: Icon(
                assignment.isCompleted
                    ? Icons.undo_rounded
                    : Icons.check_rounded,
              ),
              label: Text(
                assignment.isCompleted ? 'Mark Pending' : 'Mark Completed',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AssignmentFormSheet extends StatefulWidget {
  const _AssignmentFormSheet({
    required this.assignmentService,
    required this.courseService,
    this.existing,
  });

  final AssignmentService assignmentService;
  final CourseService courseService;
  final Assignment? existing;

  @override
  State<_AssignmentFormSheet> createState() => _AssignmentFormSheetState();
}

class _AssignmentFormSheetState extends State<_AssignmentFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  List<Course> _courses = const [];
  int? _courseId;
  DateTime _dueDate = DateTime.now();
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    if (widget.existing != null) {
      _titleController.text = widget.existing!.title;
      _descriptionController.text = widget.existing!.description;
      _courseId = widget.existing!.courseId;
      _dueDate = widget.existing!.dueDate;
    }
    _loadCourses();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _loadCourses() async {
    try {
      final courses = await widget.courseService.getAllCourses();
      if (!mounted) return;
      setState(() {
        _courses = courses;
        if (_courseId == null && courses.isNotEmpty) {
          _courseId = courses.first.id;
        }
      });
    } catch (_) {}
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _isSaving = true);
    try {
      if (widget.existing == null) {
        await widget.assignmentService.addAssignment(
          courseId: _courseId!,
          title: _titleController.text,
          description: _descriptionController.text,
          dueDate: _dueDate,
        );
      } else {
        await widget.assignmentService.updateAssignment(
          widget.existing!.copyWith(
            courseId: _courseId!,
            title: _titleController.text,
            description: _descriptionController.text,
            dueDate: _dueDate,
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
                widget.existing == null ? 'Add Assignment' : 'Edit Assignment',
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
                  labelText: 'Title',
                  border: OutlineInputBorder(),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Title is required.'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descriptionController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  border: OutlineInputBorder(),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Description is required.'
                    : null,
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () async {
                  final date = await showDatePicker(
                    context: context,
                    initialDate: _dueDate,
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2100),
                  );
                  if (date != null) setState(() => _dueDate = date);
                },
                icon: const Icon(Icons.calendar_today_outlined),
                label: Text(
                  'Due: ${DateFormat('d MMM yyyy').format(_dueDate)}',
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _isSaving ? null : _save,
                child: Text(_isSaving ? 'Saving...' : 'Save Assignment'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
