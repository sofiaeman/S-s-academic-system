import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_widgets.dart';
import '../../models/student.dart';
import '../../services/dashboard_service.dart';
import '../examinations/examinations_screen.dart';
import '../gpa/gpa_screen.dart';
import '../profile/profile_screen.dart';

/// Academic Progress Dashboard driven completely by local SQLite records.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    required this.onNavigateToTab,
    required this.refreshSignal,
    required this.onDataChanged,
    required this.themeMode,
    required this.onThemeModeChanged,
  });

  final ValueChanged<int> onNavigateToTab;
  final ValueNotifier<int> refreshSignal;
  final VoidCallback onDataChanged;
  final ThemeMode themeMode;
  final Future<void> Function(ThemeMode mode) onThemeModeChanged;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _dashboardService = DashboardService();

  DashboardSummary? _summary;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    widget.refreshSignal.addListener(_loadDashboard);
    _loadDashboard();
  }

  @override
  void didUpdateWidget(covariant DashboardScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshSignal != widget.refreshSignal) {
      oldWidget.refreshSignal.removeListener(_loadDashboard);
      widget.refreshSignal.addListener(_loadDashboard);
    }
  }

  @override
  void dispose() {
    widget.refreshSignal.removeListener(_loadDashboard);
    super.dispose();
  }

  Future<void> _loadDashboard() async {
    try {
      final summary = await _dashboardService.loadDashboard();
      if (!mounted) return;
      setState(() {
        _summary = summary;
        _isLoading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _openScreen(Widget screen) async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => screen));
    await _loadDashboard();
    widget.onDataChanged();
  }

  String _themeModeLabel(ThemeMode mode) {
    return switch (mode) {
      ThemeMode.dark => 'Dark',
      ThemeMode.light => 'Light',
      ThemeMode.system => 'System',
    };
  }

  IconData _themeModeIcon(ThemeMode mode) {
    return switch (mode) {
      ThemeMode.dark => Icons.dark_mode_rounded,
      ThemeMode.light => Icons.light_mode_rounded,
      ThemeMode.system => Icons.brightness_auto_rounded,
    };
  }

  Future<void> _showThemeModeSheet() async {
    final selected = await showModalBottomSheet<ThemeMode>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        final current = widget.themeMode;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Appearance',
                  style: Theme.of(sheetContext).textTheme.titleLarge,
                ),
                const SizedBox(height: 4),
                Text(
                  "Choose how S's Academic looks on this device.",
                  style: Theme.of(sheetContext).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                for (final mode in ThemeMode.values)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(_themeModeIcon(mode)),
                    title: Text(_themeModeLabel(mode)),
                    subtitle: Text(switch (mode) {
                      ThemeMode.dark => 'Use the dark theme',
                      ThemeMode.light => 'Use the light theme',
                      ThemeMode.system => 'Follow device setting',
                    }),
                    trailing: current == mode
                        ? Icon(
                            Icons.check_circle_rounded,
                            color: Theme.of(sheetContext).colorScheme.primary,
                          )
                        : null,
                    onTap: () => Navigator.of(sheetContext).pop(mode),
                  ),
              ],
            ),
          ),
        );
      },
    );

    if (selected == null || !mounted) return;
    await widget.onThemeModeChanged(selected);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Theme set to ${_themeModeLabel(selected)}.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(AppConstants.appName),
            Text(
              AppConstants.appTagline,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Theme: ${_themeModeLabel(widget.themeMode)}',
            icon: Icon(_themeModeIcon(widget.themeMode)),
            onPressed: _showThemeModeSheet,
          ),
          IconButton(
            tooltip: 'Student Profile',
            icon: const Icon(Icons.account_circle_outlined, size: 28),
            onPressed: () => _openScreen(
              ProfileScreen(onProfileUpdated: widget.onDataChanged),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading && _summary == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _summary == null) {
      return EmptyStateView(
        icon: Icons.error_outline_rounded,
        title: 'Unable to Load Dashboard',
        message: _error!,
        actionLabel: 'Retry',
        onAction: _loadDashboard,
      );
    }

    final summary = _summary!;
    final attendancePct = summary.overallAttendance.percentage;
    final attendanceText = attendancePct == null
        ? '-- %'
        : '${attendancePct.toStringAsFixed(1)}%';
    final attendanceLow = summary.overallAttendance.isBelowThreshold(
      summary.attendanceThreshold,
    );

    return RefreshIndicator(
      onRefresh: _loadDashboard,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _StudentGreetingCard(
            profile: summary.profile,
            onOpenProfile: () => _openScreen(
              ProfileScreen(onProfileUpdated: widget.onDataChanged),
            ),
          ),
          const SizedBox(height: 18),
          const SectionHeader(title: 'Academic Summary'),
          const SizedBox(height: 10),
          GridView.count(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.15,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              StatSummaryCard(
                title: 'Registered Courses',
                value: '${summary.totalCourses}',
                subtitle: 'Tap to manage courses',
                icon: Icons.menu_book_rounded,
                accentColor: AppTheme.primaryColor,
                onTap: () => widget.onNavigateToTab(1),
              ),
              StatSummaryCard(
                title: 'Overall Attendance',
                value: attendanceText,
                subtitle: summary.overallAttendance.hasRecords
                    ? '${summary.overallAttendance.presentCount}/${summary.overallAttendance.totalCount} present (min ${summary.attendanceThreshold.toInt()}%)'
                    : 'No classes recorded',
                icon: Icons.fact_check_outlined,
                accentColor: attendanceLow
                    ? AppTheme.dangerColor
                    : AppTheme.successColor,
                onTap: () => widget.onNavigateToTab(2),
              ),
              StatSummaryCard(
                title: 'Pending Assignments',
                value: '${summary.pendingAssignmentsCount}',
                subtitle: summary.overdueAssignmentsCount > 0
                    ? '${summary.overdueAssignmentsCount} overdue'
                    : 'Tap to view tasks',
                icon: Icons.assignment_outlined,
                accentColor: summary.overdueAssignmentsCount > 0
                    ? AppTheme.dangerColor
                    : AppTheme.warningColor,
                onTap: () => widget.onNavigateToTab(3),
              ),
              StatSummaryCard(
                title: 'Upcoming Exams',
                value: '${summary.upcomingExams.length}',
                subtitle: 'Tap for exam schedule',
                icon: Icons.event_note_outlined,
                accentColor: AppTheme.infoColor,
                onTap: () => _openScreen(
                  ExaminationsScreen(onDataChanged: widget.onDataChanged),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const SectionHeader(title: 'Academic Performance'),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: StatSummaryCard(
                  title: 'Current Semester GPA',
                  value: summary.currentSemesterGpa == null
                      ? '--'
                      : summary.currentSemesterGpa!.toStringAsFixed(2),
                  subtitle: 'Tap to calculate GPA',
                  icon: Icons.analytics_outlined,
                  accentColor: AppTheme.secondaryColor,
                  onTap: () => _openScreen(
                    GpaScreen(onDataChanged: widget.onDataChanged),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StatSummaryCard(
                  title: 'Cumulative CGPA',
                  value: summary.cumulativeCgpa == null
                      ? '--'
                      : summary.cumulativeCgpa!.toStringAsFixed(2),
                  subtitle: summary.semesterCount == 0
                      ? 'No semesters saved'
                      : '${summary.semesterCount} semester${summary.semesterCount == 1 ? '' : 's'} recorded',
                  icon: Icons.school_outlined,
                  accentColor: AppTheme.primaryColor,
                  onTap: () => _openScreen(
                    GpaScreen(onDataChanged: widget.onDataChanged),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SectionHeader(
            title: 'Upcoming Examinations',
            actionLabel: 'View All',
            onActionTap: () => _openScreen(
              ExaminationsScreen(onDataChanged: widget.onDataChanged),
            ),
          ),
          const SizedBox(height: 10),
          if (summary.upcomingExams.isEmpty)
            AppCard(
              onTap: () => _openScreen(
                ExaminationsScreen(onDataChanged: widget.onDataChanged),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.event_available_outlined,
                    color: AppTheme.textSecondary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'No upcoming examinations scheduled. Tap to add an exam.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            )
          else
            for (final exam in summary.upcomingExams.take(3)) ...[
              AppCard(
                onTap: () => _openScreen(
                  ExaminationsScreen(onDataChanged: widget.onDataChanged),
                ),
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    StatusBadge(
                      label: DateFormat.MMMd().format(exam.examDate),
                      color: AppTheme.infoColor,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            exam.title,
                            style: Theme.of(context).textTheme.titleMedium,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            '${exam.courseCode ?? ''} • ${exam.courseName ?? ''}',
                            style: Theme.of(context).textTheme.bodySmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: AppTheme.textSecondary,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
          const SizedBox(height: 18),
          const SectionHeader(title: 'Academic Warnings'),
          const SizedBox(height: 10),
          _WarningsSection(summary: summary),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

class _StudentGreetingCard extends StatelessWidget {
  const _StudentGreetingCard({
    required this.profile,
    required this.onOpenProfile,
  });

  final Student? profile;
  final VoidCallback onOpenProfile;

  @override
  Widget build(BuildContext context) {
    if (profile == null) {
      return AppCard(
        backgroundColor: AppTheme.primaryColor,
        borderColor: AppTheme.primaryColor,
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Welcome to S's Academic",
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Set up your student profile and register your semester courses to get started offline.',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.9),
                fontSize: 13,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: onOpenProfile,
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: BorderSide(color: Colors.white.withValues(alpha: 0.65)),
              ),
              icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
              label: const Text('Set Up Profile'),
            ),
          ],
        ),
      );
    }

    final p = profile!;
    return AppCard(
      onTap: onOpenProfile,
      backgroundColor: AppTheme.primaryColor,
      borderColor: AppTheme.primaryColor,
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: Colors.white.withValues(alpha: 0.2),
            child: Text(
              p.name.isNotEmpty ? p.name[0].toUpperCase() : 'S',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Hello, ${p.name}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${p.rollNumber} • ${p.department}',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontSize: 13,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  p.semester,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.edit_outlined, color: Colors.white70, size: 20),
        ],
      ),
    );
  }
}

class _WarningsSection extends StatelessWidget {
  const _WarningsSection({required this.summary});

  final DashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    if (!summary.hasAnyAcademicData) {
      return AppCard(
        child: Row(
          children: [
            const Icon(Icons.info_outline_rounded, color: AppTheme.infoColor),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'No academic records yet. Add courses, attendance, assignments, and grades to see live warnings here.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
        ),
      );
    }

    if (summary.warnings.isEmpty) {
      return AppCard(
        borderColor: AppTheme.successColor.withValues(alpha: 0.4),
        child: Row(
          children: [
            const Icon(Icons.verified_outlined, color: AppTheme.successColor),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'No active academic warnings. Attendance and deadlines are on track.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        for (final warning in summary.warnings) ...[
          AppCard(
            borderColor:
                (warning.severity == WarningSeverity.high
                        ? AppTheme.dangerColor
                        : AppTheme.warningColor)
                    .withValues(alpha: 0.45),
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.warning_amber_rounded,
                  color: warning.severity == WarningSeverity.high
                      ? AppTheme.dangerColor
                      : AppTheme.warningColor,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        warning.title,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        warning.detail,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}
