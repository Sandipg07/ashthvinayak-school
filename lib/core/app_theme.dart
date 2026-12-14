import 'package:flutter/material.dart';

import '../widgets/module_kit.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Light and dark themes for the EduNexa workspace.
///
/// Light keeps the original brand look: navy ink (#14233B) on a pale
/// canvas (#F5F7FB) with white panels. Dark uses a deep navy canvas with
/// lighter panels and light text so every screen stays readable.
abstract final class AppThemes {
  static const seed = Color(0xFF2864E8);
  static const _ink = Color(0xFF14233B);
  static const _muted = Color(0xFF718096);
  static const _border = Color(0xFFE9EDF4);

  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: Brightness.light,
    ).copyWith(
      primary: seed,
      onPrimary: Colors.white,
      surface: Colors.white,
      onSurface: _ink,
      onSurfaceVariant: _muted,
      outline: _border,
      outlineVariant: _border,
    );
    return _build(scheme, Brightness.light, const Color(0xFFF5F7FB));
  }

  static ThemeData get dark {
    final scheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: Brightness.dark,
    ).copyWith(
      primary: const Color(0xFF7FA8FF),
      onPrimary: const Color(0xFF0A1B3D),
      surface: const Color(0xFF182336),
      onSurface: const Color(0xFFEAF0FA),
      onSurfaceVariant: const Color(0xFFA5B4C9),
      outline: const Color(0xFF2E405C),
      outlineVariant: const Color(0xFF2E405C),
    );
    return _build(scheme, Brightness.dark, const Color(0xFF0E1626));
  }

  static ThemeData _build(ColorScheme scheme, Brightness brightness, Color canvas) {
    final isDark = brightness == Brightness.dark;
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: canvas,
      fontFamily: 'Inter',
      cardTheme: CardThemeData(
        color: scheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: scheme.surface,
        surfaceTintColor: Colors.transparent,
      ),
      drawerTheme: DrawerThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
      ),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? scheme.surface : Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        hintStyle: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12),
        labelStyle: TextStyle(color: scheme.onSurfaceVariant),
      ),
      iconTheme: IconThemeData(color: scheme.onSurfaceVariant),
    );
  }
}

/// Holds the chosen [ThemeMode] (`system`, `light` or `dark`) and remembers
/// the choice in local storage so it survives a page refresh.
class ThemeNotifier extends ChangeNotifier {
  ThemeNotifier() {
    _load();
  }

  static const _key = 'edunexa_theme_mode';

  ThemeMode _mode = ThemeMode.system;
  bool _disposed = false;

  ThemeMode get mode => _mode;

  bool get isDarkMode => _mode == ThemeMode.dark;

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_key);
      if (saved == null || _disposed) return;
      _mode = ThemeMode.values.firstWhere(
        (value) => value.name == saved,
        orElse: () => ThemeMode.system,
      );
      notifyListeners();
    } catch (_) {
      // Storage unavailable (for example in some tests): keep system default.
    }
  }

  Future<void> setMode(ThemeMode mode) async {
    if (_mode == mode) return;
    _mode = mode;
    if (!_disposed) notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, mode.name);
    } catch (_) {
      // Non-fatal: the choice still applies for this session.
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  /// Toggles between light and dark. When the device is in system mode this
  /// follows the current platform brightness and flips to the opposite.
  void toggle(Brightness platformBrightness) {
    final effectiveDark = _mode == ThemeMode.dark ||
        (_mode == ThemeMode.system && platformBrightness == Brightness.dark);
    setMode(effectiveDark ? ThemeMode.light : ThemeMode.dark);
  }
}

/// Theme-aware colour shortcuts for widgets that build their own surfaces
/// and text styles instead of relying on Material defaults.
extension AppThemeContext on BuildContext {
  bool get isDarkMode => Theme.of(this).brightness == Brightness.dark;

  /// Card / panel background.
  Color get kitSurface => Theme.of(this).colorScheme.surface;

  /// Main page background.
  Color get kitCanvas => Theme.of(this).scaffoldBackgroundColor;

  /// Primary text colour.
  Color get kitInk => Theme.of(this).colorScheme.onSurface;

  /// Secondary / muted text colour.
  Color get kitSubtle => Theme.of(this).colorScheme.onSurfaceVariant;

  /// Hairline borders and dividers.
  Color get kitLine => Theme.of(this).colorScheme.outlineVariant;

  /// Soft accent wash for selected rows, icon tiles, helper cards and
  /// status notes. Light mode keeps the pale brand tints, dark mode uses a
  /// translucent accent so the surface stays readable.
  Color kitWash(Color accent, {double light = .10, double dark = .20}) =>
      accent.withValues(alpha: isDarkMode ? dark : light);

  /// Slightly stronger accent tint used for washes' border.
  Color kitWashLine(Color accent, {double light = .28, double dark = .38}) =>
      accent.withValues(alpha: isDarkMode ? dark : light);

  /// Warning text that stays legible on both canvases.
  Color get kitWarn =>
      isDarkMode ? const Color(0xFFF0B64F) : const Color(0xFFB77B15);

  /// Success text that stays legible on both canvases.
  Color get kitGood =>
      isDarkMode ? const Color(0xFF5FD3A5) : const Color(0xFF15966A);
}

/// Sun/moon button that switches between light and dark theme.
/// Place it in app bars and top bars.
class ThemeToggleButton extends StatelessWidget {
  const ThemeToggleButton({super.key, this.tooltip});

  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final notifier = context.watch<ThemeNotifier?>();
    final brightness = Theme.of(context).brightness;
    final dark = brightness == Brightness.dark;
    return IconButton(
      tooltip: tooltip ?? (dark ? 'Switch to light theme' : 'Switch to dark theme'),
      icon: Icon(
        dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
        color: context.kitSubtle,
      ),
      onPressed: notifier == null
          ? null
          : () => notifier.toggle(MediaQuery.platformBrightnessOf(context)),
    );
  }
}
