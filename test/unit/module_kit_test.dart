import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ashthvinayak_international_school/widgets/module_kit.dart';

void main() {
  group('module kit formatters', () {
    test('formats dates and times from API values', () {
      expect(kitDate('2026-12-15'), '15 Dec 2026');
      expect(kitDate(null), '—');
      expect(kitTime('08:45:00'), '08:45');
      expect(kitTime(null), '—');
    });

    test('formats money in Indian compact notation', () {
      expect(kitMoney(84200000), '₹8.42L');
      expect(kitMoney(450000), '₹4,500');
      expect(kitMoney(0), '₹0');
    });

    test('title case and initials are safe', () {
      expect(kitTitleCase('marks_entry'), 'Marks Entry');
      expect(kitTitleCase(''), '');
      expect(kitInitials('Aarav Patel'), 'AP');
      expect(kitInitials(''), '?');
    });
  });

  testWidgets('kit header and stat grid render supplied values',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                KitHeader(
                  title: 'Test module',
                  subtitle: 'Checks shared components',
                  actions: [
                    FilledButton(onPressed: () {}, child: const Text('Action')),
                  ],
                ),
                KitStatGrid(stats: const [
                  KitStat(
                    label: 'Students',
                    value: '1284',
                    icon: Icons.groups_2_outlined,
                    color: kKitBlue,
                    caption: 'active records',
                  ),
                ]),
                const KitBadge(label: 'Published', color: kKitGreen),
              ],
            ),
          ),
        ),
      ),
    );

    expect(find.text('Test module'), findsOneWidget);
    expect(find.text('1284'), findsOneWidget);
    expect(find.text('Published'), findsOneWidget);
    expect(find.text('Action'), findsOneWidget);
  });
}
