import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:ashthvinayak_international_school/screens/communication/communication_page.dart';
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
  testWidgets('composing and publishing a notice works in demo mode',
      (tester) async {
    await tester.pumpWidget(_wrap(const AnnouncementsPage()));
    await tester.pumpAndSettle();

    expect(find.text('School notices, audiences and publication status'),
        findsOneWidget);
    expect(find.text('Winter break begins 22 December'), findsOneWidget);

    await tester.tap(find.text('New announcement'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Sports day trials');
    await tester.enterText(
        fields.at(1), 'Trials for the annual sports day begin on Monday.');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Draft saved. Publish it when ready.'), findsOneWidget);
    expect(find.text('Sports day trials'), findsOneWidget);

    // Let the draft snackbar clear so the publish message is shown next.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Publish').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Publish').first);
    await tester.pumpAndSettle();

    expect(find.text('Announcement published to the in-app feed.'),
        findsOneWidget);
    expect(find.text('Published'), findsWidgets);
  });

  testWidgets('draft filter separates unpublished notices', (tester) async {
    await tester.pumpWidget(_wrap(const AnnouncementsPage()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Drafts').last);
    await tester.pumpAndSettle();

    expect(find.text('Science exhibition registrations'), findsOneWidget);
    expect(find.text('Winter break begins 22 December'), findsNothing);
  });
}
