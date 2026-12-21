import 'package:flutter/material.dart';

/// Muied design tokens. Source of truth: docs/design/redesign.md.
@immutable
class MuiedColors extends ThemeExtension<MuiedColors> {
  const MuiedColors({
    required this.background,
    required this.surface,
    required this.surfaceMuted,
    required this.ink,
    required this.inkMuted,
    required this.line,
    required this.primary,
    required this.primaryDeep,
    required this.accent,
    required this.accentSoft,
    required this.success,
    required this.warning,
    required this.danger,
    required this.dangerSoft,
  });

  final Color background, surface, surfaceMuted, ink, inkMuted, line;
  final Color primary, primaryDeep, accent, accentSoft;
  final Color success, warning, danger, dangerSoft;

  static const light = MuiedColors(
    background: Color(0xFFF6F7F5),
    surface: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFEEF2F1),
    ink: Color(0xFF13282B),
    inkMuted: Color(0xFF5B6B6E),
    line: Color(0xFFDDE3E2),
    primary: Color(0xFF1F6F7A),
    primaryDeep: Color(0xFF164F57),
    accent: Color(0xFF4FB6D2),
    accentSoft: Color(0xFFE3F3F7),
    success: Color(0xFF2E8B57),
    warning: Color(0xFFC98A1B),
    // WCAG AA: white on it 6.5:1, it on dangerSoft 5.6:1.
    danger: Color(0xFFB3261E),
    dangerSoft: Color(0xFFFBE9E8),
  );

  static const dark = MuiedColors(
    background: Color(0xFF0E1718),
    surface: Color(0xFF152224),
    surfaceMuted: Color(0xFF1B2B2D),
    ink: Color(0xFFE8F0EF),
    inkMuted: Color(0xFF9AABAD),
    line: Color(0xFF26393B),
    primary: Color(0xFF5FB3BE),
    primaryDeep: Color(0xFF1F6F7A),
    accent: Color(0xFF6CC7DE),
    accentSoft: Color(0xFF173A42),
    success: Color(0xFF5CC08A),
    warning: Color(0xFFE0A93E),
    danger: Color(0xFFF07C78),
    dangerSoft: Color(0xFF3A1F1E),
  );

  static MuiedColors of(BuildContext context) =>
      Theme.of(context).extension<MuiedColors>() ??
      (Theme.of(context).brightness == Brightness.dark ? dark : light);

  @override
  MuiedColors copyWith() => this;

  @override
  MuiedColors lerp(ThemeExtension<MuiedColors>? other, double t) =>
      t < 0.5 ? this : (other as MuiedColors? ?? this);
}

/// Spacing scale.
abstract final class Space {
  static const xs = 4.0,
      s = 8.0,
      m = 12.0,
      l = 16.0,
      xl = 20.0,
      xxl = 24.0,
      x3 = 32.0,
      x4 = 40.0;
  static const screen = 20.0;
}

/// Corner radii.
abstract final class Radii {
  static const control = 12.0, section = 20.0, hero = 28.0;
}

/// Type scale. Family is bundled as 'IBMPlexSansArabic'.
abstract final class MuiedType {
  static const family = 'IBMPlexSansArabic';
  static const _tab = [FontFeature.tabularFigures()];
  static const display = TextStyle(
    fontFamily: family,
    fontSize: 32,
    height: 40 / 32,
    fontWeight: FontWeight.w600,
  );
  static const title = TextStyle(
    fontFamily: family,
    fontSize: 22,
    height: 28 / 22,
    fontWeight: FontWeight.w600,
  );
  static const headline = TextStyle(
    fontFamily: family,
    fontSize: 18,
    height: 24 / 18,
    fontWeight: FontWeight.w600,
  );
  static const body = TextStyle(
    fontFamily: family,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w400,
  );
  static const label = TextStyle(
    fontFamily: family,
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w500,
  );
  static const caption = TextStyle(
    fontFamily: family,
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w500,
  );
  static const number = TextStyle(
    fontFamily: family,
    fontWeight: FontWeight.w600,
    fontFeatures: _tab,
  );
}

/// Motion.
abstract final class Motion {
  static const fast = Duration(milliseconds: 200);
  static const sheet = Duration(milliseconds: 280);
  static const curve = Curves.easeOut;
}

/// Colors derived from the base palette (header band, on-colors).
extension MuiedColorsDerived on MuiedColors {
  bool get isDark => background.computeLuminance() < 0.2;

  /// Text and icons on [primary].
  Color get onPrimary => isDark ? background : const Color(0xFFFFFFFF);

  /// Text and icons on [danger].
  Color get onDanger => isDark ? background : const Color(0xFFFFFFFF);

  /// Header band behind the sheet in MuiedScaffold.
  Color get band => isDark ? const Color(0xFF14444B) : primary;

  /// Text and icons on [band].
  Color get onBand => isDark ? ink : const Color(0xFFFFFFFF);

  /// Text and icons on [accentSoft] (chips, tinted tags).
  Color get onAccentSoft => isDark ? ink : primaryDeep;
}

extension MuiedThemeContext on BuildContext {
  MuiedColors get colors => MuiedColors.of(this);

  /// [d], or zero when the system asks to reduce motion.
  Duration motion([Duration d = Motion.fast]) =>
      (MediaQuery.maybeDisableAnimationsOf(this) ?? false) ? Duration.zero : d;
}

/// Emphasis variants of the type scale.
extension MuiedTextStyleX on TextStyle {
  /// Semibold 600, the only emphasis weight.
  TextStyle get strong => copyWith(fontWeight: FontWeight.w600);

  /// Tabular figures for times, dates and counts.
  TextStyle get tabular =>
      copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
}
