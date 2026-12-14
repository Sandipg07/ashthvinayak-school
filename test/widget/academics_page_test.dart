import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:ashthvinayak_international_school/screens/academics/academics_page.dart';
import 'package:ashthvinayak_international_school/services/edunexa_api.dart';

Widget _wrap(Widget child) {
  return MultiProvider(
    providers: [
      Provider<EduNexaApi>(create: (_) => EduNexaApi()),
    ],
    child: MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: child,
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('academics page switches tabs and shows demo subjects',
      (tester) async {
    await tester.pumpWidget(_wrap(const AcademicsPage()));
    await tester.pumpAndSettle();

    expect(find.text('Subjects, timetable, examinations and class assignments'),
        findsOneWidget);
    expect(find.text('Mathematics'), findsWidgets);

    await tester.tap(find.text('Timetable').last);
    await tester.pumpAndSettle();
    expect(find.text('Weekly timetable'), findsOneWidget);
    expect(find.textContaining('Grade 8 A'), findsWidgets);

    await tester.tap(find.text('Exams').last);
    await tester.pumpAndSettle();
    expect(find.text('Examinations'), findsOneWidget);
    expect(find.text('Term 1 Examination'), findsOneWidget);
    expect(find.text('Published'), findsWidgets);

    await tester.tap(find.text('Assignments').last);
    await tester.pumpAndSettle();
    expect(find.text('Class assignments'), findsOneWidget);
    expect(find.text('Algebra worksheet 4'), findsOneWidget);
  });

  testWidgets('a subject can be added in demo mode', (tester) async {
    await tester.pumpWidget(_wrap(const AcademicsPage()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('New subject'));
    await tester.pumpAndSettle();
    expect(find.text('New subject'), findsWidgets);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Physics');
    await tester.enterText(fields.at(1), 'PHY101');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Subject added.'), findsOneWidget);
    expect(find.text('Physics'), findsWidgets);
  });
}
