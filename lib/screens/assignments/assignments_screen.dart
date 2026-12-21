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

enum _AssignmentFilter { all, pending, completed }

/// Assignment Management screen with status tracking, deadline alerts, and CRUD.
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
  List<Course> _courses = const [];
  _AssignmentFilter _filter = _AssignmentFilter.all;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    widget.refreshSignal?.addListener(_loadData);
    _loadData();
  }

  @override
  void didUpdateWidget(covariant AssignmentsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshSignal != widget.refreshSignal) {
      oldWidget.refreshSignal?.removeListener(_loadData);
      widget.refreshSignal?.addListener(_loadData);
    }
  }

  @override
  void dispose() {
    widget.refreshSignal?.removeListener(_loadData);
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        _assignmentService.getAllAssignments(),
        _courseService.getAllCourses(),
      ]);
      if (!mounted) return;
      setState(() {
        _assignments = results[0] as List<Assignment>;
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

  List<Assignment> get _filteredAssignments {
    switch (_filter) {
      case _AssignmentFilter.all:
        return _assignments;
      case _AssignmentFilter.pending:
        return _assignments.where((a) => !a.isCompleted).toList();
      case _AssignmentFilter.completed:
        return _assignments.where((a) => a.isCompleted).toList();
    }
  }

  Future<void> _openForm([Assignment? existing]) async {
    if (_courses.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please add a course before creating assignments.'),
        ),
      );
      return;
    }

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _AssignmentFormSheet(
        assignmentService: _assignmentService,
        courses: _courses,
        existingAssignment: existing,
      ),
    );
    if (saved == true) {
      await _loadData();
      widget.onDataChanged?.call();
    }
  }

  Future<void> _toggleStatus(Assignment assignment) async {
    if (assignment.id == null) return;
    try {
      await _assignmentService.toggleCompletion(
        assignment.id!,
        !assignment.isCompleted,
      );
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

  Future<void> _deleteAssignment(Assignment assignment) async {
    if (assignment.id == null) return;
    final confirmed = await showConfirmDialog(
      context: context,
      title: 'Delete Assignment',
      message: 'Delete "${assignment.title}"?',
    );
    if (!confirmed) return;

    try {
      await _assignmentService.deleteAssignment(assignment.id!);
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
      body: _buildBody(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('New Assignment'),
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
        title: 'Unable to Load Assignments',
        message: _error!,
        actionLabel: 'Retry',
        onAction: _loadData,
      );
    }
    if (_courses.isEmpty) {
      return const EmptyStateView(
        icon: Icons.assignment_outlined,
        title: 'No Courses Available',
        message: 'Add your courses first so you can attach assignments and submission deadlines to them.',
      );
    }

    final pendingCount = _assignments.where((a) => !a.isCompleted).length;
    final completedCount = _assignments.length - pendingCount;
    final items = _filteredAssignments;

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: [
          Row(
            children: [
              Expanded(
                child: StatSummaryCard(
                  title: 'Pending',
                  value: '$pendingCount',
                  icon: Icons.pending_actions_rounded,
                  accentColor: AppTheme.warningColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StatSummaryCard(
                  title: 'Completed',
                  value: '$completedCount',
                  icon: Icons.task_alt_rounded,
                  accentColor: AppTheme.successColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: Text('All (${_assignments.length})'),
                selected: _filter == _AssignmentFilter.all,
                onSelected: (_) =>
                    setState(() => _filter = _AssignmentFilter.all),
              ),
              ChoiceChip(
                label: Text('Pending ($pendingCount)'),
                selected: _filter == _AssignmentFilter.pending,
                onSelected: (_) =>
                    setState(() => _filter = _AssignmentFilter.pending),
              ),
              ChoiceChip(
                label: Text('Completed ($completedCount)'),
                selected: _filter == _AssignmentFilter.completed,
                onSelected: (_) =>
                    setState(() => _filter = _AssignmentFilter.completed),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (items.isEmpty)
            AppCard(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Text(
                    _assignments.isEmpty
                        ? 'No assignments added yet. Tap "New Assignment" to track your deadlines.'
                        : 'No assignments match the selected filter.',
                    style: Theme.of(context).textTheme.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  FilledButton.tonalIcon(
                    onPressed: () => _openForm(),
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Add Assignment'),
                  ),
                ],
              ),
            )
          else
            for (final assignment in items) ...[
              _AssignmentCard(
                assignment: assignment,
                onToggle: () => _toggleStatus(assignment),
                onEdit: () => _openForm(assignment),
                onDelete: () => _deleteAssignment(assignment),
              ),
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }
}

class _AssignmentCard extends StatelessWidget {
  const _AssignmentCard({
    required this.assignment,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
  });

  final Assignment assignment;
  final VoidCallback onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final overdue = assignment.isOverdue();
    final dueSoon = assignment.isDueSoon();

    late final String statusLabel;
    late final Color statusColor;
    if (assignment.isCompleted) {
      statusLabel = 'Completed';
      statusColor = AppTheme.successColor;
    } else if (overdue) {
      statusLabel = 'Overdue';
      statusColor = AppTheme.dangerColor;
    } else if (dueSoon) {
      statusLabel = 'Due Soon';
      statusColor = AppTheme.warningColor;
    } else {
      statusLabel = 'Upcoming';
      statusColor = AppTheme.infoColor;
    }

    return AppCard(
      borderColor: overdue
          ? AppTheme.dangerColor.withValues(alpha: 0.45)
          : AppTheme.borderColor,
      padding: const EdgeInsets.all(12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Checkbox(value: assignment.isCompleted, onChanged: (_) => onToggle()),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  assignment.title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    decoration: assignment.isCompleted
                        ? TextDecoration.lineThrough
                        : null,
                    color: assignment.isCompleted
                        ? AppTheme.textSecondary
                        : AppTheme.textPrimary,
                  ),
                ),
                if (assignment.description.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    assignment.description,
                    style: Theme.of(context).textTheme.bodySmall,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    StatusBadge(
                      label: assignment.courseCode ?? 'Course',
                      color: AppTheme.primaryColor,
                    ),
                    StatusBadge(label: statusLabel, color: statusColor),
                    StatusBadge(
                      label:
                          'Due ${DateFormat.MMMd().format(assignment.dueDate)}',
                      color: overdue
                          ? AppTheme.dangerColor
                          : AppTheme.textSecondary,
                      icon: Icons.event_outlined,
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
              PopupMenuItem(value: 'edit', child: Text('Edit')),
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

class _AssignmentFormSheet extends StatefulWidget {
  const _AssignmentFormSheet({
    required this.assignmentService,
    required this.courses,
    this.existingAssignment,
  });

  final AssignmentService assignmentService;
  final List<Course> courses;
  final Assignment? existingAssignment;

  @override
  State<_AssignmentFormSheet> createState() => _AssignmentFormSheetState();
}

class _AssignmentFormSheetState extends State<_AssignmentFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descController;
  late int _selectedCourseId;
  late DateTime _dueDate;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingAssignment;
    _titleController = TextEditingController(text: existing?.title ?? '');
    _descController = TextEditingController(text: existing?.description ?? '');
    _selectedCourseId = existing?.courseId ?? widget.courses.first.id!;
    _dueDate = existing?.dueDate ?? DateTime.now().add(const Duration(days: 3));
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _pickDueDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 3),
    );
    if (picked != null && mounted) {
      setState(() => _dueDate = picked);
    }
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _isSubmitting = true);

    try {
      if (widget.existingAssignment == null) {
        await widget.assignmentService.addAssignment(
          courseId: _selectedCourseId,
          title: _titleController.text,
          description: _descController.text,
          dueDate: _dueDate,
        );
      } else {
        await widget.assignmentService.updateAssignment(
          widget.existingAssignment!.copyWith(
            courseId: _selectedCourseId,
            title: _titleController.text,
            description: _descController.text,
            dueDate: _dueDate,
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
    final isEditing = widget.existingAssignment != null;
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
                isEditing ? 'Edit Assignment' : 'New Assignment',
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
                  if (value != null) {
                    setState(() => _selectedCourseId = value);
                  }
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _titleController,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Assignment Title',
                  hintText: 'e.g. Binary Search Tree Lab',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Title is required';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descController,
                maxLines: 3,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Description (Optional)',
                  hintText: 'Instructions or submission notes',
                ),
              ),
              const SizedBox(height: 12),
              InkWell(
                onTap: _pickDueDate,
                borderRadius: BorderRadius.circular(12),
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Submission Deadline',
                    prefixIcon: Icon(Icons.event_outlined, size: 18),
                  ),
                  child: Text(DateFormat.yMMMEd().format(_dueDate)),
                ),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _isSubmitting ? null : _submit,
                child: Text(
                  _isSubmitting
                      ? 'Saving...'
                      : (isEditing ? 'Update Assignment' : 'Save Assignment'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
