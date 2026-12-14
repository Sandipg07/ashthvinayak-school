import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:ashthvinayak_international_school/core/app_theme.dart';
import 'package:ashthvinayak_international_school/widgets/module_kit.dart';

Widget _app(ThemeNotifier notifier, {Widget? home}) {
  return ChangeNotifierProvider<ThemeNotifier>.value(
    value: notifier,
    child: Consumer<ThemeNotifier>(
      builder: (context, value, _) => MaterialApp(
        theme: AppThemes.light,
        darkTheme: AppThemes.dark,
        themeMode: value.mode,
        home: home ?? const Scaffold(body: Center(child: ThemeToggleButton())),
      ),
    ),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('light and dark themes expose opposite brightness and surfaces', () {
    final light = AppThemes.light;
    final dark = AppThemes.dark;

    expect(light.brightness, Brightness.light);
    expect(dark.brightness, Brightness.dark);
    expect(light.scaffoldBackgroundColor, const Color(0xFFF5F7FB));
    expect(dark.scaffoldBackgroundColor, const Color(0xFF0E1626));
    expect(light.colorScheme.surface, Colors.white);
    expect(dark.colorScheme.surface, isNot(Colors.white));
    // Text and surface must stay far apart for contrast in both modes.
    expect(dark.colorScheme.onSurface, isNot(dark.colorScheme.surface));
    expect(light.colorScheme.onSurface, isNot(light.colorScheme.surface));
  });

  testWidgets('toggle button switches the workspace between light and dark',
      (tester) async {
    final notifier = ThemeNotifier();
    addTearDown(notifier.dispose);

    await tester.pumpWidget(_app(notifier));
    await tester.pumpAndSettle();

    expect(Theme.of(tester.element(find.byType(ThemeToggleButton))).brightness,
        Brightness.light);
    expect(find.byIcon(Icons.dark_mode_outlined), findsOneWidget);

    await tester.tap(find.byType(ThemeToggleButton));
    await tester.pumpAndSettle();

    expect(notifier.mode, ThemeMode.dark);
    expect(Theme.of(tester.element(find.byType(ThemeToggleButton))).brightness,
        Brightness.dark);
    expect(find.byIcon(Icons.light_mode_outlined), findsOneWidget);

    await tester.tap(find.byType(ThemeToggleButton));
    await tester.pumpAndSettle();
    expect(notifier.mode, ThemeMode.light);
  });

  testWidgets('shared panels follow the dark surface instead of staying white',
      (tester) async {
    final notifier = ThemeNotifier();
    addTearDown(notifier.dispose);
    await notifier.setMode(ThemeMode.dark);

    await tester.pumpWidget(_app(
      notifier,
      home: const Scaffold(
        body: SizedBox(width: 400, child: KitPanel(child: Text('Panel'))),
      ),
    ));
    await tester.pumpAndSettle();

    final container = tester.widgetList<Container>(find.byType(Container)).firstWhere(
          (widget) =>
              widget.decoration is BoxDecoration &&
              (widget.decoration as BoxDecoration).borderRadius != null,
        );
    final decoration = container.decoration as BoxDecoration;
    expect(decoration.color, AppThemes.dark.colorScheme.surface);
    expect(decoration.color, isNot(Colors.white));
  });
}
