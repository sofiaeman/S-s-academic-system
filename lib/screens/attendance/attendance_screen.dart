import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_widgets.dart';
import '../../models/attendance.dart';
import '../../models/course.dart';
import '../../services/attendance_service.dart';
import '../../services/course_service.dart';
import '../../services/preferences_service.dart';

/// Attendance Management screen: daily recording, summaries, threshold alerts,
/// and attendance history per course.
class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key, this.refreshSignal, this.onDataChanged});

  final ValueNotifier<int>? refreshSignal;
  final VoidCallback? onDataChanged;

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  final _attendanceService = AttendanceService();
  final _courseService = CourseService();
  final _preferencesService = PreferencesService.instance;

  List<Course> _courses = const [];
  List<AttendanceRecord> _history = const [];
  Map<int, AttendanceSummary> _summaries = const {};
  double _threshold = 75.0;

  int? _selectedCourseId;
  DateTime _selectedDate = DateTime.now();
  bool _isLoading = true;
  bool _isRecording = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    widget.refreshSignal?.addListener(_loadData);
    _loadData();
  }

  @override
  void didUpdateWidget(covariant AttendanceScreen oldWidget) {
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
      final courses = await _courseService.getAllCourses();
      final summaries = await _attendanceService.getSummariesByCourse();
      final threshold = await _preferencesService.getAttendanceThreshold();

      int? activeCourseId = _selectedCourseId;
      if (activeCourseId != null &&
          !courses.any((c) => c.id == activeCourseId)) {
        activeCourseId = null;
      }
      activeCourseId ??= courses.isNotEmpty ? courses.first.id : null;

      final history = await _attendanceService.getAttendanceHistory(
        courseId: activeCourseId,
      );

      if (!mounted) return;
      setState(() {
        _courses = courses;
        _summaries = summaries;
        _threshold = threshold;
        _selectedCourseId = activeCourseId;
        _history = history;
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

  Future<void> _selectCourse(int? courseId) async {
    setState(() {
      _selectedCourseId = courseId;
    });
    try {
      final history = await _attendanceService.getAttendanceHistory(
        courseId: courseId,
      );
      if (!mounted) return;
      setState(() => _history = history);
    } catch (e) {
      if (!mounted) return;
      _showError(e.toString());
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate.isAfter(now) ? now : _selectedDate,
      firstDate: DateTime(now.year - 2),
      lastDate: now,
    );
    if (picked != null && mounted) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _record(AttendanceStatus status) async {
    final courseId = _selectedCourseId;
    if (courseId == null) return;

    setState(() => _isRecording = true);
    try {
      await _attendanceService.recordAttendance(
        courseId: courseId,
        date: _selectedDate,
        status: status,
      );
      if (!mounted) return;
      await _loadData();
      widget.onDataChanged?.call();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Marked ${status.label} for ${DateFormat.yMMMd().format(_selectedDate)}.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      _showError(e.toString());
    } finally {
      if (mounted) {
        setState(() => _isRecording = false);
      }
    }
  }

  Future<void> _toggleRecordStatus(AttendanceRecord record) async {
    if (record.id == null) return;
    final nextStatus = record.status == AttendanceStatus.present
        ? AttendanceStatus.absent
        : AttendanceStatus.present;
    try {
      await _attendanceService.updateStatus(
        recordId: record.id!,
        status: nextStatus,
      );
      await _loadData();
      widget.onDataChanged?.call();
    } catch (e) {
      if (!mounted) return;
      _showError(e.toString());
    }
  }

  Future<void> _deleteRecord(AttendanceRecord record) async {
    if (record.id == null) return;
    final confirmed = await showConfirmDialog(
      context: context,
      title: 'Delete Attendance Entry',
      message:
          'Remove attendance record on ${DateFormat.yMMMd().format(record.date)}?',
    );
    if (!confirmed) return;

    try {
      await _attendanceService.deleteRecord(record.id!);
      await _loadData();
      widget.onDataChanged?.call();
    } catch (e) {
      if (!mounted) return;
      _showError(e.toString());
    }
  }

  Future<void> _editThreshold() async {
    final controller = TextEditingController(
      text: _threshold.toStringAsFixed(0),
    );
    final updated = await showDialog<double>(
      context: context,
      builder: (dialogContext) {
        String? validationError;
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Required Attendance Threshold'),
              content: TextField(
                controller: controller,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Minimum Percentage (%)',
                  suffixText: '%',
                  errorText: validationError,
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () {
                    final parsed = double.tryParse(controller.text.trim());
                    if (parsed == null || parsed < 1 || parsed > 100) {
                      setDialogState(() {
                        validationError = 'Enter a value between 1 and 100';
                      });
                      return;
                    }
                    Navigator.of(dialogContext).pop(parsed);
                  },
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );
    controller.dispose();

    if (updated != null) {
      await _preferencesService.setAttendanceThreshold(updated);
      if (!mounted) return;
      setState(() => _threshold = updated);
      widget.onDataChanged?.call();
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
        title: const Text('Attendance'),
        actions: [
          IconButton(
            tooltip: 'Attendance Threshold (${_threshold.toInt()}%)',
            icon: const Icon(Icons.tune_rounded),
            onPressed: _editThreshold,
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
        title: 'Unable to Load Attendance',
        message: _error!,
        actionLabel: 'Retry',
        onAction: _loadData,
      );
    }
    if (_courses.isEmpty) {
      return const EmptyStateView(
        icon: Icons.fact_check_outlined,
        title: 'No Courses Available',
        message: 'Register at least one course in the Courses tab before recording daily attendance.',
      );
    }

    final selectedCourse = _courses.firstWhere(
      (c) => c.id == _selectedCourseId,
      orElse: () => _courses.first,
    );
    final selectedSummary =
        _summaries[selectedCourse.id] ??
        const AttendanceSummary(presentCount: 0, totalCount: 0);

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _RecordAttendanceCard(
            courses: _courses,
            selectedCourseId: _selectedCourseId ?? _courses.first.id!,
            selectedDate: _selectedDate,
            isRecording: _isRecording,
            onCourseChanged: _selectCourse,
            onPickDate: _pickDate,
            onMarkPresent: () => _record(AttendanceStatus.present),
            onMarkAbsent: () => _record(AttendanceStatus.absent),
          ),
          const SizedBox(height: 18),
          SectionHeader(
            title: 'Course Attendance (${_threshold.toInt()}% min)',
          ),
          const SizedBox(height: 10),
          for (final course in _courses) ...[
            _CourseAttendanceTile(
              course: course,
              summary:
                  _summaries[course.id] ??
                  const AttendanceSummary(presentCount: 0, totalCount: 0),
              threshold: _threshold,
              isSelected: course.id == selectedCourse.id,
              onTap: () => _selectCourse(course.id),
            ),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 10),
          SectionHeader(
            title:
                '${selectedCourse.code} History (${selectedSummary.totalCount})',
          ),
          const SizedBox(height: 10),
          if (_history.isEmpty)
            AppCard(
              child: Text(
                'No attendance recorded yet for ${selectedCourse.name}. Unrecorded dates are not counted as absent.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            )
          else
            for (final entry in _history) ...[
              _HistoryItemCard(
                record: entry,
                onToggle: () => _toggleRecordStatus(entry),
                onDelete: () => _deleteRecord(entry),
              ),
              const SizedBox(height: 8),
            ],
        ],
      ),
    );
  }
}

class _RecordAttendanceCard extends StatelessWidget {
  const _RecordAttendanceCard({
    required this.courses,
    required this.selectedCourseId,
    required this.selectedDate,
    required this.isRecording,
    required this.onCourseChanged,
    required this.onPickDate,
    required this.onMarkPresent,
    required this.onMarkAbsent,
  });

  final List<Course> courses;
  final int selectedCourseId;
  final DateTime selectedDate;
  final bool isRecording;
  final ValueChanged<int?> onCourseChanged;
  final VoidCallback onPickDate;
  final VoidCallback onMarkPresent;
  final VoidCallback onMarkAbsent;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Record Daily Attendance',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<int>(
            initialValue: selectedCourseId,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Select Course'),
            items: courses
                .map(
                  (course) => DropdownMenuItem<int>(
                    value: course.id,
                    child: Text(
                      '${course.code} — ${course.name}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )
                .toList(),
            onChanged: onCourseChanged,
          ),
          const SizedBox(height: 12),
          InkWell(
            onTap: onPickDate,
            borderRadius: BorderRadius.circular(12),
            child: InputDecorator(
              decoration: const InputDecoration(
                labelText: 'Date',
                prefixIcon: Icon(Icons.calendar_today_outlined, size: 18),
              ),
              child: Text(DateFormat.yMMMEd().format(selectedDate)),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: isRecording ? null : onMarkPresent,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.successColor,
                  ),
                  icon: const Icon(Icons.check_circle_outline_rounded),
                  label: const Text('Present'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: isRecording ? null : onMarkAbsent,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.dangerColor,
                  ),
                  icon: const Icon(Icons.cancel_outlined),
                  label: const Text('Absent'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CourseAttendanceTile extends StatelessWidget {
  const _CourseAttendanceTile({
    required this.course,
    required this.summary,
    required this.threshold,
    required this.isSelected,
    required this.onTap,
  });

  final Course course;
  final AttendanceSummary summary;
  final double threshold;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final pct = summary.percentage;
    final belowThreshold = summary.isBelowThreshold(threshold);
    final statusColor = pct == null
        ? AppTheme.textSecondary
        : (belowThreshold ? AppTheme.dangerColor : AppTheme.successColor);

    return AppCard(
      onTap: onTap,
      borderColor: isSelected
          ? AppTheme.primaryColor
          : (belowThreshold
                ? AppTheme.dangerColor.withValues(alpha: 0.5)
                : AppTheme.borderColor),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${course.code} • ${course.name}',
                      style: Theme.of(context).textTheme.titleMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      summary.hasRecords
                          ? '${summary.presentCount} present out of ${summary.totalCount} classes'
                          : 'No classes recorded yet',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              StatusBadge(
                label: pct == null ? 'No Data' : '${pct.toStringAsFixed(1)}%',
                color: statusColor,
                icon: belowThreshold ? Icons.warning_amber_rounded : null,
              ),
            ],
          ),
          if (pct != null) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: (pct / 100).clamp(0.0, 1.0),
                minHeight: 7,
                backgroundColor: AppTheme.borderColor,
                valueColor: AlwaysStoppedAnimation<Color>(statusColor),
              ),
            ),
            if (belowThreshold) ...[
              const SizedBox(height: 6),
              Text(
                'Below required ${threshold.toInt()}% attendance threshold',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.dangerColor,
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _HistoryItemCard extends StatelessWidget {
  const _HistoryItemCard({
    required this.record,
    required this.onToggle,
    required this.onDelete,
  });

  final AttendanceRecord record;
  final VoidCallback onToggle;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final isPresent = record.status == AttendanceStatus.present;
    final color = isPresent ? AppTheme.successColor : AppTheme.dangerColor;

    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Icon(
            isPresent ? Icons.check_circle_rounded : Icons.cancel_rounded,
            color: color,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  DateFormat.yMMMEd().format(record.date),
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
                Text(
                  record.status.label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: onToggle,
            child: Text(isPresent ? 'Set Absent' : 'Set Present'),
          ),
          IconButton(
            tooltip: 'Delete entry',
            icon: const Icon(
              Icons.delete_outline_rounded,
              color: AppTheme.textSecondary,
            ),
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }
}
