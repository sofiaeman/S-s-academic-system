import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ss_academic_system/main.dart';

void main() {
  testWidgets(
    'AppShell renders 4 PRD primary navigation tabs and switches cleanly',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});

      await tester.pumpWidget(const SsAcademicApp());
      await tester.pumpAndSettle();

      expect(find.text("S's Academic"), findsOneWidget);
      expect(find.text('Dashboard'), findsOneWidget);
      expect(find.text('Courses'), findsAtLeastNWidgets(1));
      expect(find.text('Attendance'), findsOneWidget);
      expect(find.text('Assignments'), findsOneWidget);

      await tester.tap(find.text('Courses').last);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Attendance').last);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Assignments').last);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Dashboard').last);
      await tester.pumpAndSettle();
    },
  );
}
