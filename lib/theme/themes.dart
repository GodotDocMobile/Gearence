import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';

import 'package:godotclassreference/isar/manager/settings_repository.dart';
import 'package:godotclassreference/theme/app_settings_scope.dart';

const Color godotSeedColor = Color(0xFF478CBF);

const String kMonoFontFamily = 'JetbrainsMono';
const List<String> kMonoFontFallback = ['monospace'];

final ColorScheme _lightColorScheme = ColorScheme.fromSeed(
  seedColor: godotSeedColor,
  brightness: Brightness.light,
).copyWith(
  primary: const Color(0xFF478CBF),
  onPrimary: Colors.white,
  primaryContainer: const Color(0xFFD4E8F7),
  onPrimaryContainer: const Color(0xFF0B2B42),
  secondary: const Color(0xFF7A6BB5),
  onSecondary: Colors.white,
  secondaryContainer: const Color(0xFFEAE4F7),
  onSecondaryContainer: const Color(0xFF2A1E4D),
  tertiary: const Color(0xFFC9852B),
  onTertiary: Colors.white,
  tertiaryContainer: const Color(0xFFF8E8D2),
  onTertiaryContainer: const Color(0xFF4A2C05),
  surface: const Color(0xFFFFFFFF),
  onSurface: const Color(0xFF1A232D),
  onSurfaceVariant: const Color(0xFF5C6B7A),
  surfaceContainerLowest: const Color(0xFFF6F8FB),
  surfaceContainerLow: const Color(0xFFF0F4F9),
  surfaceContainer: const Color(0xFFE8EEF5),
  surfaceContainerHigh: const Color(0xFFE2E9F2),
  surfaceContainerHighest: const Color(0xFFDCE5EF),
  outline: const Color(0xFFC4D0DD),
  outlineVariant: const Color(0xFFD8E1EA),
);

final ColorScheme _darkColorScheme = ColorScheme.fromSeed(
  seedColor: godotSeedColor,
  brightness: Brightness.dark,
).copyWith(
  primary: const Color(0xFF7FB6E3),
  onPrimary: const Color(0xFF0B2B42),
  primaryContainer: const Color(0xFF1D3A52),
  onPrimaryContainer: const Color(0xFFD4E8F7),
  secondary: const Color(0xFFB8A9E3),
  onSecondary: const Color(0xFF2A1E4D),
  secondaryContainer: const Color(0xFF3A2F5C),
  onSecondaryContainer: const Color(0xFFEAE4F7),
  tertiary: const Color(0xFFE6B36A),
  onTertiary: const Color(0xFF4A2C05),
  tertiaryContainer: const Color(0xFF5A3A12),
  onTertiaryContainer: const Color(0xFFF8E8D2),
  surface: const Color(0xFF161E27),
  onSurface: const Color(0xFFE6EDF5),
  onSurfaceVariant: const Color(0xFFA8B6C5),
  surfaceContainerLowest: const Color(0xFF0F141A),
  surfaceContainerLow: const Color(0xFF131A22),
  surfaceContainer: const Color(0xFF1B242E),
  surfaceContainerHigh: const Color(0xFF222D3A),
  surfaceContainerHighest: const Color(0xFF2B3745),
  outline: const Color(0xFF3C4B5D),
  outlineVariant: const Color(0xFF2D3A48),
);

ThemeData _buildTheme(ColorScheme scheme, Brightness brightness) {
  final bool isDark = brightness == Brightness.dark;
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor:
        isDark ? const Color(0xFF0F141A) : const Color(0xFFF6F8FB),
    appBarTheme: AppBarThemeData(
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
    ),
    drawerTheme: DrawerThemeData(
      backgroundColor: scheme.surface,
    ),
  );
}

final ThemeData lightTheme = _buildTheme(_lightColorScheme, Brightness.light);
final ThemeData darkTheme = _buildTheme(_darkColorScheme, Brightness.dark);

// Unified app text-size scale: 0..4 slider maps to 1.0x..1.6x.
const double TEXT_SCALE_FACTOR = 0.15;

int _fontSizeSetting(BuildContext context) {
  final scope = AppSettingsScope.maybeOf(context);
  if (scope != null) return scope.fontSize;
  return GetIt.I<SettingsRepository>().getFontSize().intValue ?? 0;
}

bool _monospaceSetting(BuildContext context) {
  final scope = AppSettingsScope.maybeOf(context);
  if (scope != null) return scope.monospace;
  return GetIt.I<SettingsRepository>().getMonospace().boolValue ?? false;
}

/// Base body style (unscaled). Scaling is applied once by [MediaQuery].
TextStyle scaledTextStyle(BuildContext context) {
  return DefaultTextStyle.of(context).style.copyWith(fontSize: 14);
}

/// Applies the app font-size setting on top of the platform text scale once.
MediaQueryData scaledMediaQueryData(BuildContext context) {
  final media = MediaQuery.of(context);
  final appScale = 1 + _fontSizeSetting(context) * TEXT_SCALE_FACTOR;
  final systemScale = media.textScaler.scale(1.0);
  return media.copyWith(
    textScaler: TextScaler.linear(systemScale * appScale),
  );
}

TextStyle nonScaleTextStyle(BuildContext context) {
  return DefaultTextStyle.of(context).style.copyWith(fontSize: 14);
}

MediaQueryData nonScaledMediaQueryData(BuildContext context) {
  return MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling);
}

/// Forces the bundled monospace font while preserving the supplied base style.
TextStyle monoTextStyle(BuildContext context, {TextStyle? baseStyle}) {
  final base = baseStyle ?? DefaultTextStyle.of(context).style;
  return base.copyWith(
    fontFamily: kMonoFontFamily,
    fontFamilyFallback: kMonoFontFallback,
  );
}

/// Uses the monospace font only when the user enabled the setting.
TextStyle monoOptionalStyle(BuildContext context, {TextStyle? baseStyle}) {
  final base = baseStyle ?? DefaultTextStyle.of(context).style;
  if (_monospaceSetting(context)) {
    return monoTextStyle(context, baseStyle: base);
  }
  return base;
}

/// HighlightView uses a raw RichText (no MediaQuery scaling), so bake the
/// current effective text scale into the code-block base style.
TextStyle scaledCodeBlockTextStyle(BuildContext context) {
  final scale = MediaQuery.textScalerOf(context).scale(1.0);
  return TextStyle(
    fontSize: 14 * scale,
    fontFamily: kMonoFontFamily,
    fontFamilyFallback: kMonoFontFallback,
  );
}
