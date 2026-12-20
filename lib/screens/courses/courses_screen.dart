import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_widgets.dart';
import '../../models/course.dart';
import '../../services/course_service.dart';
import '../../services/student_service.dart';

/// Course Management screen supporting full CRUD and semester duplicate checks.
class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key, this.refreshSignal, this.onDataChanged});

  final ValueNotifier<int>? refreshSignal;
  final VoidCallback? onDataChanged;

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  final _courseService = CourseService();
  final _studentService = StudentService();

  List<Course> _courses = const [];
  String _defaultSemester = 'Semester 1';
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    widget.refreshSignal?.addListener(_loadCourses);
    _loadCourses();
  }

  @override
  void didUpdateWidget(covariant CoursesScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshSignal != widget.refreshSignal) {
      oldWidget.refreshSignal?.removeListener(_loadCourses);
      widget.refreshSignal?.addListener(_loadCourses);
    }
  }

  @override
  void dispose() {
    widget.refreshSignal?.removeListener(_loadCourses);
    super.dispose();
  }

  Future<void> _loadCourses() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        _courseService.getAllCourses(),
        _studentService.getProfile(),
      ]);
      if (!mounted) return;
      final courses = results[0] as List<Course>;
      final profile = results[1] as dynamic;
      setState(() {
        _courses = courses;
        if (profile != null && (profile.semester as String).isNotEmpty) {
          _defaultSemester = profile.semester as String;
        }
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

  Future<void> _openCourseForm([Course? existing]) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _CourseFormSheet(
        courseService: _courseService,
        existingCourse: existing,
        defaultSemester: _defaultSemester,
      ),
    );

    if (saved == true) {
      await _loadCourses();
      widget.onDataChanged?.call();
    }
  }

  Future<void> _deleteCourse(Course course) async {
    if (course.id == null) return;
    final confirmed = await showConfirmDialog(
      context: context,
      title: 'Delete Course',
      message:
          'Delete "${course.name}" (${course.code})? Attendance, assignments, and examinations linked to this course will also be removed.',
    );
    if (!confirmed) return;

    try {
      await _courseService.deleteCourse(course.id!);
      if (!mounted) return;
      await _loadCourses();
      widget.onDataChanged?.call();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('${course.code} deleted.')));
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

  double get _totalCreditHours =>
      _courses.fold(0.0, (sum, c) => sum + c.creditHours);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Courses')),
      body: _buildBody(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openCourseForm(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Course'),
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
        title: 'Unable to Load Courses',
        message: _error!,
        actionLabel: 'Retry',
        onAction: _loadCourses,
      );
    }
    if (_courses.isEmpty) {
      return EmptyStateView(
        icon: Icons.menu_book_rounded,
        title: 'No Courses Registered',
        message: 'Add your semester courses with course codes and credit hours to track attendance, assignments, and exams.',
        actionLabel: 'Add First Course',
        onAction: () => _openCourseForm(),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadCourses,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: [
          Row(
            children: [
              Expanded(
                child: StatSummaryCard(
                  title: 'Registered Courses',
                  value: '${_courses.length}',
                  icon: Icons.menu_book_rounded,
                  accentColor: AppTheme.primaryColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StatSummaryCard(
                  title: 'Total Credits',
                  value: _totalCreditHours == _totalCreditHours.roundToDouble()
                      ? '${_totalCreditHours.toInt()}'
                      : _totalCreditHours.toStringAsFixed(1),
                  icon: Icons.timelapse_rounded,
                  accentColor: AppTheme.secondaryColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const SectionHeader(title: 'Course List'),
          const SizedBox(height: 10),
          for (final course in _courses) ...[
            _CourseCard(
              course: course,
              onEdit: () => _openCourseForm(course),
              onDelete: () => _deleteCourse(course),
            ),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}

class _CourseCard extends StatelessWidget {
  const _CourseCard({
    required this.course,
    required this.onEdit,
    required this.onDelete,
  });

  final Course course;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              course.code,
              style: const TextStyle(
                color: AppTheme.primaryColor,
                fontWeight: FontWeight.w800,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  course.name,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    StatusBadge(
                      label: '${course.formattedCreditHours} Credits',
                      color: AppTheme.secondaryColor,
                    ),
                    StatusBadge(
                      label: course.semester,
                      color: AppTheme.textSecondary,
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

class _CourseFormSheet extends StatefulWidget {
  const _CourseFormSheet({
    required this.courseService,
    required this.defaultSemester,
    this.existingCourse,
  });

  final CourseService courseService;
  final String defaultSemester;
  final Course? existingCourse;

  @override
  State<_CourseFormSheet> createState() => _CourseFormSheetState();
}

class _CourseFormSheetState extends State<_CourseFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _codeController;
  late final TextEditingController _creditsController;
  late final TextEditingController _semesterController;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingCourse;
    _nameController = TextEditingController(text: existing?.name ?? '');
    _codeController = TextEditingController(text: existing?.code ?? '');
    _creditsController = TextEditingController(
      text: existing?.formattedCreditHours ?? '3',
    );
    _semesterController = TextEditingController(
      text: existing?.semester ?? widget.defaultSemester,
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _codeController.dispose();
    _creditsController.dispose();
    _semesterController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final credits = double.parse(_creditsController.text.trim());
    setState(() => _isSubmitting = true);

    try {
      if (widget.existingCourse == null) {
        await widget.courseService.addCourse(
          name: _nameController.text,
          code: _codeController.text,
          creditHours: credits,
          semester: _semesterController.text,
        );
      } else {
        await widget.courseService.updateCourse(
          widget.existingCourse!.copyWith(
            name: _nameController.text,
            code: _codeController.text,
            creditHours: credits,
            semester: _semesterController.text,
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
    final isEditing = widget.existingCourse != null;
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
                isEditing ? 'Edit Course' : 'Add Course',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Course Name',
                  hintText: 'e.g. Data Structures & Algorithms',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Course name is required';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: TextFormField(
                      controller: _codeController,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        labelText: 'Course Code',
                        hintText: 'e.g. CS-201',
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Code required';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: TextFormField(
                      controller: _creditsController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Credit Hours',
                        hintText: '3',
                      ),
                      validator: (value) {
                        final parsed = double.tryParse(value?.trim() ?? '');
                        if (parsed == null || parsed <= 0 || parsed > 12) {
                          return 'Enter 0.5-12';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _semesterController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Semester',
                  hintText: 'e.g. Semester 4',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Semester is required';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _isSubmitting ? null : _submit,
                child: Text(
                  _isSubmitting
                      ? 'Saving...'
                      : (isEditing ? 'Update Course' : 'Save Course'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
