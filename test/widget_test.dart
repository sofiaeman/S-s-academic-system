import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ss_academic_system/main.dart';

void main() {
  testWidgets('AppShell renders primary navigation tabs and switches cleanly', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'auth_is_logged_in': true,
      'auth_user_name': 'Test User',
      'auth_user_email': 'test@example.com',
    });

    await tester.pumpWidget(const SsAcademicApp());
    await tester.pumpAndSettle();

    expect(find.text("S's Academic"), findsOneWidget);
    expect(find.text('Dashboard'), findsOneWidget);
    expect(find.text('Courses'), findsAtLeastNWidgets(1));
    expect(find.text('Attendance'), findsOneWidget);
    expect(find.text('Assignments'), findsOneWidget);
    expect(find.text('Study Tools'), findsOneWidget);

    await tester.tap(find.text('Courses').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Attendance').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Assignments').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Dashboard').last);
    await tester.pumpAndSettle();
  });
}
