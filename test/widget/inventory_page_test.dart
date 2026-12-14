import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:ashthvinayak_international_school/screens/inventory/inventory_page.dart';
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
  testWidgets('inventory page shows stock and low-stock alerts',
      (tester) async {
    await tester.pumpWidget(_wrap(const InventoryPage()));
    await tester.pumpAndSettle();

    expect(find.text('Stock levels, reorder alerts and movements'),
        findsOneWidget);
    expect(find.text('A4 copier paper'), findsWidgets);
    expect(find.text('42 reams'), findsOneWidget);
    expect(find.text('Low stock'), findsWidgets);
  });

  testWidgets('receiving stock updates the item quantity', (tester) async {
    await tester.pumpWidget(_wrap(const InventoryPage()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Movement').first);
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), '5');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Stock movement recorded.'), findsOneWidget);
    expect(find.text('47 reams'), findsOneWidget);
    expect(find.text('+5'), findsOneWidget);
  });

  testWidgets('issued stock cannot push demo quantity below zero',
      (tester) async {
    await tester.pumpWidget(_wrap(const InventoryPage()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Movement').first);
    await tester.pumpAndSettle();

    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('issued').last);
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), '1000');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Stock cannot become negative.'), findsOneWidget);
    expect(find.text('42 reams'), findsOneWidget);
  });
}
