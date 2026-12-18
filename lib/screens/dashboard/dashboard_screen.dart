import 'package:flutter/material.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/module_placeholder_screen.dart';

/// Day 1 Academic Progress Dashboard foundation.
///
/// Displays starter academic overview cards, quick module navigation, and
/// an insights panel ready to be connected to SQLite records on Day 4.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.onNavigateToTab,
  });

  final ValueChanged<int> onNavigateToTab;

  void _openModule(BuildContext context, Widget screen) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => screen),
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
            tooltip: 'Student Profile',
            icon: const Icon(Icons.account_circle_outlined, size: 28),
            onPressed: () => _openModule(
              context,
              const ModulePlaceholderScreen(
                title: 'Student Profile',
                subtitle: 'Identity, department & active semester',
                icon: Icons.person_outline_rounded,
                accentColor: AppTheme.primaryColor,
                scheduledDay: 'Scheduled: Day 2 (Developer 1)',
                plannedFeatures: [
                  'Add and update student name, roll number, department, and semester',
                  'Persist profile details offline with SQLite',
                  'Display student summary banner across the app',
                ],
              ),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {},
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _HeroGreetingCard(
              onSetupProfile: () => _openModule(
                context,
                const ModulePlaceholderScreen(
                  title: 'Student Profile',
                  subtitle: 'Identity, department & active semester',
                  icon: Icons.person_outline_rounded,
                  accentColor: AppTheme.primaryColor,
                  scheduledDay: 'Scheduled: Day 2 (Developer 1)',
                  plannedFeatures: [
                    'Add and update student name, roll number, department, and semester',
                    'Persist profile details offline with SQLite',
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            const SectionHeader(title: 'Academic Overview'),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.18,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                StatSummaryCard(
                  title: 'Attendance',
                  value: '-- %',
                  subtitle: 'Threshold: 75%',
                  icon: Icons.fact_check_outlined,
                  accentColor: AppTheme.successColor,
                  onTap: () => onNavigateToTab(2),
                ),
                StatSummaryCard(
                  title: 'Pending Tasks',
                  value: '0',
                  subtitle: 'Assignments due',
                  icon: Icons.assignment_outlined,
                  accentColor: AppTheme.warningColor,
                  onTap: () => onNavigateToTab(2),
                ),
                StatSummaryCard(
                  title: 'Upcoming Exams',
                  value: '0',
                  subtitle: 'Scheduled tests',
                  icon: Icons.event_note_outlined,
                  accentColor: AppTheme.infoColor,
                  onTap: () => onNavigateToTab(3),
                ),
                StatSummaryCard(
                  title: 'Current CGPA',
                  value: '0.00',
                  subtitle: 'Scale: 4.00',
                  icon: Icons.school_outlined,
                  accentColor: AppTheme.primaryColor,
                  onTap: () => onNavigateToTab(3),
                ),
              ],
            ),
            const SizedBox(height: 22),
            SectionHeader(
              title: 'Quick Access',
              actionLabel: 'All Modules',
              onActionTap: () => onNavigateToTab(4),
            ),
            const SizedBox(height: 12),
            _QuickAccessGrid(
              onNavigateToTab: onNavigateToTab,
              onOpenScreen: (screen) => _openModule(context, screen),
            ),
            const SizedBox(height: 22),
            const SectionHeader(title: 'Academic Suggestions'),
            const SizedBox(height: 12),
            AppCard(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.infoColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.lightbulb_outline_rounded,
                      color: AppTheme.infoColor,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Getting Started',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Once your profile, courses, attendance, and grades are added, personalized academic suggestions will appear here automatically.',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                fontSize: 13,
                                height: 1.45,
                              ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

class _HeroGreetingCard extends StatelessWidget {
  const _HeroGreetingCard({required this.onSetupProfile});

  final VoidCallback onSetupProfile;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.primaryColor, AppTheme.secondaryColor],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'Offline Academic Workspace',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Text(
            "Welcome to S's Academic",
            style: TextStyle(
              color: Colors.white,
              fontSize: 21,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Track courses, attendance, assignments, exams, GPA, study sessions, and notes in one place.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.88),
              fontSize: 13,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: onSetupProfile,
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              side: BorderSide(color: Colors.white.withValues(alpha: 0.6)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
            label: const Text('Set Up Student Profile'),
          ),
        ],
      ),
    );
  }
}

class _QuickAccessGrid extends StatelessWidget {
  const _QuickAccessGrid({
    required this.onNavigateToTab,
    required this.onOpenScreen,
  });

  final ValueChanged<int> onNavigateToTab;
  final ValueChanged<Widget> onOpenScreen;

  @override
  Widget build(BuildContext context) {
    final items = [
      _QuickActionItem(
        label: 'Courses',
        icon: Icons.menu_book_rounded,
        color: AppTheme.primaryColor,
        onTap: () => onNavigateToTab(1),
      ),
      _QuickActionItem(
        label: 'Attendance',
        icon: Icons.how_to_reg_rounded,
        color: AppTheme.successColor,
        onTap: () => onNavigateToTab(2),
      ),
      _QuickActionItem(
        label: 'Assignments',
        icon: Icons.task_alt_rounded,
        color: AppTheme.warningColor,
        onTap: () => onNavigateToTab(2),
      ),
      _QuickActionItem(
        label: 'GPA Calc',
        icon: Icons.calculate_outlined,
        color: AppTheme.secondaryColor,
        onTap: () => onNavigateToTab(3),
      ),
      _QuickActionItem(
        label: 'Study Plan',
        icon: Icons.calendar_today_rounded,
        color: AppTheme.accentTeal,
        onTap: () => onOpenScreen(
          const ModulePlaceholderScreen(
            title: 'Study Planner & Timetable',
            subtitle: 'Weekly study blocks & daily goals',
            icon: Icons.calendar_today_rounded,
            accentColor: AppTheme.accentTeal,
            scheduledDay: 'Scheduled: Day 3 (Developer 2)',
            plannedFeatures: [
              'Create weekly study schedules by subject',
              'Set and track daily study goals',
            ],
          ),
        ),
      ),
      _QuickActionItem(
        label: 'Notes',
        icon: Icons.sticky_note_2_outlined,
        color: Colors.deepPurple,
        onTap: () => onOpenScreen(
          const ModulePlaceholderScreen(
            title: 'Subject Notes',
            subtitle: 'Course-wise study notes',
            icon: Icons.sticky_note_2_outlined,
            accentColor: Colors.deepPurple,
            scheduledDay: 'Scheduled: Day 3 (Developer 2)',
            plannedFeatures: [
              'Create, edit, and delete subject notes',
              'Organize notes cleanly by course',
            ],
          ),
        ),
      ),
    ];

    return GridView.builder(
      itemCount: items.length,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 1.05,
      ),
      itemBuilder: (context, index) {
        final item = items[index];
        return AppCard(
          onTap: item.onTap,
          padding: const EdgeInsets.all(10),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: item.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(item.icon, color: item.color, size: 22),
              ),
              const SizedBox(height: 8),
              Text(
                item.label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _QuickActionItem {
  const _QuickActionItem({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
}
