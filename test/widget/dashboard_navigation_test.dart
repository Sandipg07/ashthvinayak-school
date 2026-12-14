import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:ashthvinayak_international_school/screens/dashboard/dashboard_page.dart';
import 'package:ashthvinayak_international_school/services/auth_service.dart';
import 'package:ashthvinayak_international_school/services/edunexa_api.dart';

Widget _wrap() {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => AuthService()),
      Provider<EduNexaApi>(create: (_) => EduNexaApi()),
    ],
    child: const MaterialApp(home: DashboardPage()),
  );
}

void main() {
  testWidgets('sidebar opens every connected workspace module',
      (tester) async {
    tester.view.physicalSize = const Size(1500, 1500);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_wrap());
    await tester.pumpAndSettle();

    expect(find.text('Good morning, School Admin 👋'), findsOneWidget);

    await tester.tap(find.text('Academics'));
    await tester.pumpAndSettle();
    expect(find.text('Subjects, timetable, examinations and class assignments'),
        findsOneWidget);

    await tester.tap(find.text('Library'));
    await tester.pumpAndSettle();
    expect(find.text('Catalogue, issue and return records'), findsOneWidget);

    await tester.tap(find.text('Transport'));
    await tester.pumpAndSettle();
    expect(find.text('Fleet, routes, stops and student allocation'),
        findsOneWidget);

    await tester.tap(find.text('Visitors & gate'));
    await tester.pumpAndSettle();
    expect(find.text('Check-in, host details and gate passes'), findsOneWidget);

    await tester.tap(find.text('Reports'));
    await tester.pumpAndSettle();
    expect(find.text('Enrollment, attendance, admissions and fee collection'),
        findsOneWidget);
  });

  testWidgets('quick action opens the announcements module', (tester) async {
    tester.view.physicalSize = const Size(1500, 1500);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_wrap());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Quick action'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Post an announcement'));
    await tester.pumpAndSettle();

    expect(find.text('School notices, audiences and publication status'),
        findsOneWidget);
  });
}
