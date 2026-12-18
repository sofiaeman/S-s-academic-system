import 'package:flutter_test/flutter_test.dart';
import 'package:ss_academic_system/main.dart';

void main() {
  testWidgets('App shell renders dashboard and primary navigation tabs', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const SsAcademicApp());
    await tester.pumpAndSettle();

    expect(find.text("Welcome to S's Academic"), findsOneWidget);
    expect(find.text('Dashboard'), findsOneWidget);
    expect(find.text('Courses'), findsAtLeastNWidgets(1));
    expect(find.text('Coursework'), findsOneWidget);
    expect(find.text('Academics'), findsOneWidget);
    expect(find.text('More'), findsOneWidget);

    await tester.tap(find.text('Coursework'));
    await tester.pumpAndSettle();
    expect(find.text('Attendance Management'), findsOneWidget);

    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    expect(find.text('Workspace & Tools'), findsOneWidget);
    expect(find.text('Study Planner & Timetable'), findsOneWidget);
  });
}
