import 'package:flutter/material.dart';

import 'cgpa_prediction_screen.dart';
import 'daily_goals_screen.dart';
import 'study_notes_screen.dart';
import 'study_planner_screen.dart';

class StudyToolsScreen extends StatelessWidget {
  const StudyToolsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Study Tools'),
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: 'Planner'),
              Tab(text: 'Notes'),
              Tab(text: 'Goals'),
              Tab(text: 'CGPA Prediction'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            StudyPlannerScreen(),
            StudyNotesScreen(),
            DailyGoalsScreen(),
            CgpaPredictionScreen(),
          ],
        ),
      ),
    );
  }
}
