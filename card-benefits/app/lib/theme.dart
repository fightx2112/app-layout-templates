import 'package:flutter/material.dart';

/// The colors that differ between themes beyond what [ColorScheme] holds.
class Palette extends ThemeExtension<Palette> {
  const Palette({
    required this.panel,
    required this.accent,
    required this.border,
    required this.warn,
  });

  /// Dark background of the summary box, side rail and paywall.
  final Color panel;

  /// Highlight color on [panel].
  final Color accent;
  final Color border;
  final Color warn;

  static Palette of(BuildContext context) =>
      Theme.of(context).extension<Palette>()!;

  @override
  Palette copyWith() => this;

  @override
  Palette lerp(Palette? other, double t) =>
      t < 0.5 || other == null ? this : other;
}

enum AppTheme {
  blackGold(
    'Black & Gold',
    Brightness.dark,
    Color(0xFFD9BC7A),
    Color(0xFF0B0B0C),
    Color(0xFF17171A),
    Color(0xFF000000),
    Color(0xFFD9BC7A),
    Color(0xFF3A3326),
  ),
  emerald(
    'Emerald',
    Brightness.light,
    Color(0xFF0B5D47),
    Color(0xFFF3F5F0),
    Color(0xFFFFFFFF),
    Color(0xFF10261F),
    Color(0xFFC8F169),
    Color(0xFFE0E5DF),
  ),
  midnight(
    'Midnight',
    Brightness.dark,
    Color(0xFF9CC3FF),
    Color(0xFF0C1424),
    Color(0xFF142038),
    Color(0xFF070D19),
    Color(0xFF9CC3FF),
    Color(0xFF263552),
  ),
  ivory(
    'Ivory',
    Brightness.light,
    Color(0xFF6F5418),
    Color(0xFFFAF6EC),
    Color(0xFFFFFDF7),
    Color(0xFF231D10),
    Color(0xFFE3C785),
    Color(0xFFE8DFC8),
  );

  const AppTheme(
    this.label,
    this.brightness,
    this.primary,
    this.ground,
    this.surface,
    this.panel,
    this.accent,
    this.border,
  );

  final String label;
  final Brightness brightness;
  final Color primary, ground, surface, panel, accent, border;

  /// The one theme in the free version.
  static const free = blackGold;

  ThemeData get data {
    final dark = brightness == Brightness.dark;
    final onPrimary = dark ? const Color(0xFF111111) : Colors.white;
    return ThemeData(
      colorScheme:
          ColorScheme.fromSeed(
            seedColor: primary,
            brightness: brightness,
          ).copyWith(
            primary: primary,
            onPrimary: onPrimary,
            surface: ground,
            surfaceContainerLow: surface,
          ),
      scaffoldBackgroundColor: ground,
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: border),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
      ),
      extensions: [
        Palette(
          panel: panel,
          accent: accent,
          border: border,
          warn: dark ? const Color(0xFFF2A07B) : const Color(0xFF9A3412),
        ),
      ],
    );
  }
}
