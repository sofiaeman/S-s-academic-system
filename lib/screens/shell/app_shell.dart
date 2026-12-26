import 'package:flutter/material.dart';

import '../assignments/assignments_screen.dart';
import '../attendance/attendance_screen.dart';
import '../courses/courses_screen.dart';
import '../dashboard/dashboard_screen.dart';
import '../study_tools/study_tools_screen.dart';

/// Root navigation shell with the 4 primary bottom navigation destinations
/// defined in PRD.md: Dashboard, Courses, Attendance, and Assignments.
class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    this.onSignedOut,
    required this.themeMode,
    required this.onThemeModeChanged,
  });

  final VoidCallback? onSignedOut;
  final ThemeMode themeMode;
  final Future<void> Function(ThemeMode mode) onThemeModeChanged;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _selectedIndex = 0;
  final ValueNotifier<int> _refreshSignal = ValueNotifier<int>(0);

  @override
  void dispose() {
    _refreshSignal.dispose();
    super.dispose();
  }

  void _notifyDataChanged() {
    _refreshSignal.value++;
  }

  void _setTab(int index) {
    if (index == _selectedIndex) return;
    setState(() => _selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      DashboardScreen(
        onNavigateToTab: _setTab,
        refreshSignal: _refreshSignal,
        onDataChanged: _notifyDataChanged,
        themeMode: widget.themeMode,
        onThemeModeChanged: widget.onThemeModeChanged,
      ),
      CoursesScreen(
        refreshSignal: _refreshSignal,
        onDataChanged: _notifyDataChanged,
      ),
      AttendanceScreen(
        refreshSignal: _refreshSignal,
        onDataChanged: _notifyDataChanged,
      ),
      AssignmentsScreen(
        refreshSignal: _refreshSignal,
        onDataChanged: _notifyDataChanged,
      ),
      const StudyToolsScreen(),
    ];

    return Scaffold(
      body: IndexedStack(index: _selectedIndex, children: pages),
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
            label: 'Attendance',
          ),
          NavigationDestination(
            icon: Icon(Icons.assignment_outlined),
            selectedIcon: Icon(Icons.assignment_rounded),
            label: 'Assignments',
          ),
          NavigationDestination(
            icon: Icon(Icons.school_outlined),
            selectedIcon: Icon(Icons.school_rounded),
            label: 'Study Tools',
          ),
        ],
      ),
    );
  }
}
