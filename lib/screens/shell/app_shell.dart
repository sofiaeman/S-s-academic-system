import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/module_placeholder_screen.dart';
import '../dashboard/dashboard_screen.dart';

/// Root navigation shell providing smooth switching across all core modules.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _selectedIndex = 0;

  void _setTab(int index) {
    if (index == _selectedIndex) return;
    setState(() => _selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      DashboardScreen(onNavigateToTab: _setTab),
      const ModulePlaceholderScreen(
        title: 'Courses',
        subtitle: 'Course catalog & credit hours',
        icon: Icons.menu_book_rounded,
        accentColor: AppTheme.primaryColor,
        scheduledDay: 'Scheduled: Day 2 (Developer 1)',
        plannedFeatures: [
          'Add, edit, view, and delete courses',
          'Store course name, course code, and credit hours',
        ],
      ),
      const _CourseworkHubTab(),
      const _AcademicsHubTab(),
      const _MoreModulesTab(),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _setTab,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard_rounded),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book_rounded),
            label: 'Courses',
          ),
          NavigationDestination(
            icon: Icon(Icons.fact_check_outlined),
            selectedIcon: Icon(Icons.fact_check_rounded),
            label: 'Coursework',
          ),
          NavigationDestination(
            icon: Icon(Icons.school_outlined),
            selectedIcon: Icon(Icons.school_rounded),
            label: 'Academics',
          ),
          NavigationDestination(
            icon: Icon(Icons.grid_view_outlined),
            selectedIcon: Icon(Icons.grid_view_rounded),
            label: 'More',
          ),
        ],
      ),
    );
  }
}

/// Groups Attendance and Assignments under a single bottom navigation tab.
class _CourseworkHubTab extends StatelessWidget {
  const _CourseworkHubTab();

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Coursework'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Attendance'),
              Tab(text: 'Assignments'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            ModulePlaceholderScreen(
              title: 'Attendance Management',
              subtitle: 'Daily records, percentages & low-attendance alerts',
              icon: Icons.how_to_reg_rounded,
              accentColor: AppTheme.successColor,
              scheduledDay: 'Scheduled: Day 2 (Developer 2)',
              showAppBar: false,
              plannedFeatures: [
                'Record daily attendance per course',
                'View attendance history and course percentages',
                'Highlight courses below the required threshold',
              ],
            ),
            ModulePlaceholderScreen(
              title: 'Assignment Management',
              subtitle: 'Deadlines, pending & completed tasks',
              icon: Icons.assignment_outlined,
              accentColor: AppTheme.warningColor,
              scheduledDay: 'Scheduled: Day 2 (Developer 2)',
              showAppBar: false,
              plannedFeatures: [
                'Add assignments with titles, descriptions, and deadlines',
                'Track pending and completed status',
                'Display upcoming deadlines',
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Groups Examinations and GPA/CGPA Calculator under one tab.
class _AcademicsHubTab extends StatelessWidget {
  const _AcademicsHubTab();

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Academics'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Exams'),
              Tab(text: 'GPA & CGPA'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            ModulePlaceholderScreen(
              title: 'Examination Management',
              subtitle: 'Exam timetable & obtained marks',
              icon: Icons.event_note_outlined,
              accentColor: AppTheme.infoColor,
              scheduledDay: 'Scheduled: Day 3 (Developer 1)',
              showAppBar: false,
              plannedFeatures: [
                'Add exam schedules with date and course details',
                'Record and review obtained marks',
              ],
            ),
            ModulePlaceholderScreen(
              title: 'GPA & CGPA Calculator',
              subtitle: 'Semester GPA, cumulative CGPA & target planner',
              icon: Icons.calculate_outlined,
              accentColor: AppTheme.primaryColor,
              scheduledDay: 'Scheduled: Day 3 (Developer 1)',
              showAppBar: false,
              plannedFeatures: [
                'Calculate semester GPA from credit hours and grade points',
                'Maintain previous semester records for cumulative CGPA',
                'Calculate required GPA to hit a target CGPA',
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Directory for Student Profile, Study Planner, and Subject Notes.
class _MoreModulesTab extends StatelessWidget {
  const _MoreModulesTab();

  void _open(BuildContext context, Widget page) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => page),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Workspace & Tools')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _ModuleTile(
            title: 'Student Profile',
            subtitle: 'Name, roll number, department & semester',
            icon: Icons.person_outline_rounded,
            color: AppTheme.primaryColor,
            onTap: () => _open(
              context,
              const ModulePlaceholderScreen(
                title: 'Student Profile',
                subtitle: 'Identity, department & active semester',
                icon: Icons.person_outline_rounded,
                accentColor: AppTheme.primaryColor,
                scheduledDay: 'Scheduled: Day 2 (Developer 1)',
                plannedFeatures: [
                  'Add and update student name, roll number, department, and semester',
                  'Display student details offline',
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          _ModuleTile(
            title: 'Study Planner & Timetable',
            subtitle: 'Weekly study sessions & daily goals',
            icon: Icons.calendar_today_rounded,
            color: AppTheme.accentTeal,
            onTap: () => _open(
              context,
              const ModulePlaceholderScreen(
                title: 'Study Planner & Timetable',
                subtitle: 'Weekly study blocks & daily goals',
                icon: Icons.calendar_today_rounded,
                accentColor: AppTheme.accentTeal,
                scheduledDay: 'Scheduled: Day 3 (Developer 2)',
                plannedFeatures: [
                  'Create weekly study schedules organized by subject',
                  'Set and monitor daily study goals',
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          _ModuleTile(
            title: 'Notes Management',
            subtitle: 'Create and organize course-wise notes',
            icon: Icons.sticky_note_2_outlined,
            color: Colors.deepPurple,
            onTap: () => _open(
              context,
              const ModulePlaceholderScreen(
                title: 'Subject Notes',
                subtitle: 'Course-wise study notes',
                icon: Icons.sticky_note_2_outlined,
                accentColor: Colors.deepPurple,
                scheduledDay: 'Scheduled: Day 3 (Developer 2)',
                plannedFeatures: [
                  'Create, edit, and delete subject notes',
                  'Filter and organize notes by course',
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ModuleTile extends StatelessWidget {
  const _ModuleTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 2),
                Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
          const Icon(
            Icons.chevron_right_rounded,
            color: AppTheme.textSecondary,
          ),
        ],
      ),
    );
  }
}
