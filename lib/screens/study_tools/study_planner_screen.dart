import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_widgets.dart';
import '../../models/course.dart';
import '../../models/study_session.dart';
import '../../services/course_service.dart';
import '../../services/study_planner_service.dart';

class StudyPlannerScreen extends StatefulWidget {
  const StudyPlannerScreen({super.key});

  @override
  State<StudyPlannerScreen> createState() => _StudyPlannerScreenState();
}

class _StudyPlannerScreenState extends State<StudyPlannerScreen> {
  final _courseService = CourseService();
  final _plannerService = StudyPlannerService();
  List<Course> _courses = const [];
  List<StudySession> _sessions = const [];
  bool _loading = true;
  String? _error;

  static const _days = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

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
      final sessions = await _plannerService.getSessions();
      if (!mounted) return;
      setState(() {
        _courses = courses;
        _sessions = sessions;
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

  Future<void> _openForm([StudySession? existing]) async {
    if (_courses.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Add a course before scheduling study sessions'),
        ),
      );
      return;
    }
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _SessionForm(
        courses: _courses,
        existing: existing,
        service: _plannerService,
        initialDay: existing?.dayOfWeek ?? 1,
        days: _days,
      ),
    );
    if (saved == true) await _load();
  }

  Future<void> _delete(StudySession session) async {
    if (session.id == null) return;
    final confirmed = await showConfirmDialog(
      context: context,
      title: 'Delete Study Session',
      message: 'Remove this scheduled study session?',
    );
    if (!confirmed) return;
    await _plannerService.deleteSession(session.id!);
    await _load();
  }

  String _formatTime(int minutes) {
    final hours = minutes ~/ 60;
    final mins = minutes % 60;
    final suffix = hours >= 12 ? 'PM' : 'AM';
    final displayHour = hours == 0 ? 12 : (hours > 12 ? hours - 12 : hours);
    return '${displayHour.toString().padLeft(2, '0')}:${mins.toString().padLeft(2, '0')} $suffix';
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return EmptyStateView(
        icon: Icons.error_outline_rounded,
        title: 'Unable to Load Timetable',
        message: _error!,
        actionLabel: 'Retry',
        onAction: _load,
      );
    }
    final today = DateTime.now().weekday;
    return DefaultTabController(
      length: 7,
      initialIndex: today - 1,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Weekly Study Planner'),
          bottom: TabBar(
            isScrollable: true,
            tabs: List.generate(
              7,
              (index) => Tab(text: _days[index].substring(0, 3)),
            ),
          ),
          actions: [
            IconButton(
              onPressed: () => _openForm(),
              tooltip: 'Add session',
              icon: const Icon(Icons.add_rounded),
            ),
          ],
        ),
        body: TabBarView(
          children: List.generate(7, (dayIndex) {
            final daySessions =
                _sessions
                    .where((session) => session.dayOfWeek == dayIndex + 1)
                    .toList()
                  ..sort((a, b) => a.startMinutes.compareTo(b.startMinutes));
            if (daySessions.isEmpty) {
              return EmptyStateView(
                icon: Icons.event_available_rounded,
                title: dayIndex + 1 == today
                    ? 'No Study Sessions Today'
                    : 'No Study Sessions',
                message: 'Add a session for ${_days[dayIndex]}.',
                actionLabel: 'Add Session',
                onAction: () => _openForm(
                  StudySession(
                    courseId: _courses.first.id!,
                    dayOfWeek: dayIndex + 1,
                    startMinutes: 540,
                    endMinutes: 600,
                    createdAt: DateTime.now(),
                  ),
                ),
              );
            }
            return RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                children: [
                  if (dayIndex + 1 == today)
                    Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryColor.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text(
                        'Today',
                        style: TextStyle(
                          color: AppTheme.primaryColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  for (final session in daySessions)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: AppCard(
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _courses
                                            .where(
                                              (course) =>
                                                  course.id == session.courseId,
                                            )
                                            .map((course) => course.name)
                                            .firstOrNull ??
                                        'Unknown Subject',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium,
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    '${_formatTime(session.startMinutes)} - ${_formatTime(session.endMinutes)}',
                                    style: const TextStyle(
                                      color: AppTheme.primaryColor,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  if (session.location?.isNotEmpty == true) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      session.location!,
                                      style: const TextStyle(
                                        color: AppTheme.textSecondary,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            PopupMenuButton<String>(
                              onSelected: (value) {
                                if (value == 'edit') _openForm(session);
                                if (value == 'delete') _delete(session);
                              },
                              itemBuilder: (_) => const [
                                PopupMenuItem(
                                  value: 'edit',
                                  child: Text('Edit'),
                                ),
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
            );
          }),
        ),
      ),
    );
  }
}

class _SessionForm extends StatefulWidget {
  const _SessionForm({
    required this.courses,
    required this.service,
    required this.initialDay,
    required this.days,
    this.existing,
  });

  final List<Course> courses;
  final StudyPlannerService service;
  final int initialDay;
  final List<String> days;
  final StudySession? existing;

  @override
  State<_SessionForm> createState() => _SessionFormState();
}

class _SessionFormState extends State<_SessionForm> {
  final _formKey = GlobalKey<FormState>();
  late int _courseId;
  late int _day;
  late TimeOfDay _start;
  late TimeOfDay _end;
  late final TextEditingController _location;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _courseId = existing?.courseId ?? widget.courses.first.id!;
    _day = existing?.dayOfWeek ?? widget.initialDay;
    _start = _time(existing?.startMinutes ?? 540);
    _end = _time(existing?.endMinutes ?? 600);
    _location = TextEditingController(text: existing?.location ?? '');
  }

  TimeOfDay _time(int minutes) =>
      TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60);

  int _minutes(TimeOfDay time) => time.hour * 60 + time.minute;

  @override
  void dispose() {
    _location.dispose();
    super.dispose();
  }

  Future<void> _pickStart() async {
    final value = await showTimePicker(context: context, initialTime: _start);
    if (value != null) setState(() => _start = value);
  }

  Future<void> _pickEnd() async {
    final value = await showTimePicker(context: context, initialTime: _end);
    if (value != null) setState(() => _end = value);
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_minutes(_start) >= _minutes(_end)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Start time must be earlier than end time'),
        ),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      final session = StudySession(
        id: widget.existing?.id,
        courseId: _courseId,
        dayOfWeek: _day,
        startMinutes: _minutes(_start),
        endMinutes: _minutes(_end),
        location: _location.text,
        createdAt: widget.existing?.createdAt ?? DateTime.now(),
      );
      if (widget.existing == null) {
        await widget.service.addSession(session);
      } else {
        await widget.service.updateSession(session);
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
                widget.existing == null
                    ? 'Add Study Session'
                    : 'Edit Study Session',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<int>(
                initialValue: _courseId,
                decoration: const InputDecoration(labelText: 'Subject'),
                items: widget.courses
                    .map(
                      (course) => DropdownMenuItem<int>(
                        value: course.id,
                        child: Text(course.name),
                      ),
                    )
                    .toList(),
                onChanged: (value) => setState(() => _courseId = value!),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                initialValue: _day,
                decoration: const InputDecoration(labelText: 'Day'),
                items: List.generate(
                  7,
                  (index) => DropdownMenuItem(
                    value: index + 1,
                    child: Text(widget.days[index]),
                  ),
                ),
                onChanged: (value) => setState(() => _day = value!),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _pickStart,
                      child: Text('Start: ${_start.format(context)}'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _pickEnd,
                      child: Text('End: ${_end.format(context)}'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _location,
                decoration: const InputDecoration(
                  labelText: 'Location (optional)',
                  hintText: 'Library, Room 204',
                ),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _saving ? null : _submit,
                child: Text(_saving ? 'Saving...' : 'Save Session'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
