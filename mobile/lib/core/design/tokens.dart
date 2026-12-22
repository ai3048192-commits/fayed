// FAYED design tokens. Every color, size, spacing, radius, shadow and motion
// value used by the UI comes from this file. Do not hard-code values in
// widgets; add a token here instead.

import 'package:material_ui/material_ui.dart';

/// Brand palette for one brightness.
@immutable
class FayedColors extends ThemeExtension<FayedColors> {
  const FayedColors({
    required this.primary,
    required this.primaryLight,
    required this.primarySoft,
    required this.background,
    required this.surface,
    required this.surfaceMuted,
    required this.textPrimary,
    required this.textSecondary,
    required this.accent,
    required this.accentSoft,
    required this.success,
    required this.successSoft,
    required this.warning,
    required this.warningSoft,
    required this.error,
    required this.errorSoft,
    required this.info,
    required this.infoSoft,
    required this.border,
    required this.onPrimary,
    required this.scrim,
  });

  final Color primary;
  final Color primaryLight;
  final Color primarySoft;
  final Color background;
  final Color surface;
  final Color surfaceMuted;
  final Color textPrimary;
  final Color textSecondary;
  final Color accent;
  final Color accentSoft;
  final Color success;
  final Color successSoft;
  final Color warning;
  final Color warningSoft;
  final Color error;
  final Color errorSoft;
  final Color info;
  final Color infoSoft;
  final Color border;
  final Color onPrimary;
  final Color scrim;

  static const light = FayedColors(
    primary: Color(0xFF116B4D),
    primaryLight: Color(0xFF1B9A70),
    primarySoft: Color(0xFFDDF3E8),
    background: Color(0xFFF4FAF6),
    surface: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFEDF5F0),
    textPrimary: Color(0xFF172B24),
    textSecondary: Color(0xFF5F6E66), // darkened from #718078 (3.9:1) to 5.1:1 on background
    accent: Color(0xFFF4C96B),
    accentSoft: Color(0xFFFCF1D9),
    success: Color(0xFF12704E), // text-safe variant of #16845B (5.2:1 on successSoft)
    successSoft: Color(0xFFDDF3E8),
    warning: Color(0xFF8F5300), // text-safe variant of #E99A35 (5.3:1 on warningSoft)
    warningSoft: Color(0xFFFCEBD5),
    error: Color(0xFFAD2F2F), // text-safe variant of #D94B4B (5.3:1 on errorSoft)
    errorSoft: Color(0xFFFBE3E3),
    info: Color(0xFF2F6F8F),
    infoSoft: Color(0xFFE0EEF4),
    border: Color(0xFFE2EBE5),
    onPrimary: Color(0xFFFFFFFF),
    scrim: Color(0x66172B24),
  );

  static const dark = FayedColors(
    primary: Color(0xFF35B887),
    primaryLight: Color(0xFF5CCBA0),
    primarySoft: Color(0xFF1B3A2E),
    background: Color(0xFF0D1713),
    surface: Color(0xFF16231D),
    surfaceMuted: Color(0xFF1C2C25),
    textPrimary: Color(0xFFF2F7F4),
    textSecondary: Color(0xFFA1B2A8),
    accent: Color(0xFFF4C96B),
    accentSoft: Color(0xFF3A3220),
    success: Color(0xFF4CC995),
    successSoft: Color(0xFF173A2B),
    warning: Color(0xFFF0B061),
    warningSoft: Color(0xFF3A2C17),
    error: Color(0xFFF07B7B),
    errorSoft: Color(0xFF3D1E1E),
    info: Color(0xFF7CC0E0),
    infoSoft: Color(0xFF1A2F3A),
    border: Color(0xFF293A31),
    onPrimary: Color(0xFF0D1713),
    scrim: Color(0x99000000),
  );

  /// Brand gradient for hero headers, emphasized tiles and selected states.
  LinearGradient get brandGradient => LinearGradient(
        begin: AlignmentDirectional.topStart,
        end: AlignmentDirectional.bottomEnd,
        colors: [primaryLight, primary],
      );

  @override
  FayedColors copyWith() => this;

  @override
  FayedColors lerp(ThemeExtension<FayedColors>? other, double t) {
    if (other is! FayedColors) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return FayedColors(
      primary: l(primary, other.primary),
      primaryLight: l(primaryLight, other.primaryLight),
      primarySoft: l(primarySoft, other.primarySoft),
      background: l(background, other.background),
      surface: l(surface, other.surface),
      surfaceMuted: l(surfaceMuted, other.surfaceMuted),
      textPrimary: l(textPrimary, other.textPrimary),
      textSecondary: l(textSecondary, other.textSecondary),
      accent: l(accent, other.accent),
      accentSoft: l(accentSoft, other.accentSoft),
      success: l(success, other.success),
      successSoft: l(successSoft, other.successSoft),
      warning: l(warning, other.warning),
      warningSoft: l(warningSoft, other.warningSoft),
      error: l(error, other.error),
      errorSoft: l(errorSoft, other.errorSoft),
      info: l(info, other.info),
      infoSoft: l(infoSoft, other.infoSoft),
      border: l(border, other.border),
      onPrimary: l(onPrimary, other.onPrimary),
      scrim: l(scrim, other.scrim),
    );
  }
}

/// Spacing scale — multiples of 4.
abstract final class Space {
  static const double x1 = 4;
  static const double x2 = 8;
  static const double x3 = 12;
  static const double x4 = 16;
  static const double x5 = 20;
  static const double x6 = 24;
  static const double x8 = 32;
  static const double x10 = 40;
  static const double x12 = 48;

  static const double screen = x5; // 20
  static const double card = x4; // 16
  static const double section = x6; // 24
  static const double gap = x3; // 12

  static const EdgeInsets screenPadding = EdgeInsets.symmetric(horizontal: screen);
  static const EdgeInsets cardPadding = EdgeInsets.all(card);
}

/// Corner radii.
abstract final class Radii {
  static const double small = 8;
  static const double input = 12;
  static const double button = 14;
  static const double card = 18;
  static const double sheet = 24;
  static const double pill = 999;

  static BorderRadius get smallR => BorderRadius.circular(small);
  static BorderRadius get inputR => BorderRadius.circular(input);
  static BorderRadius get buttonR => BorderRadius.circular(button);
  static BorderRadius get cardR => BorderRadius.circular(card);
  static BorderRadius get sheetR => BorderRadius.circular(sheet);
}

/// Soft, low elevation shadows.
abstract final class Shadows {
  static List<BoxShadow> card(Brightness b) => b == Brightness.light
      ? const [BoxShadow(color: Color(0x0F172B24), blurRadius: 16, offset: Offset(0, 4))]
      : const [BoxShadow(color: Color(0x33000000), blurRadius: 16, offset: Offset(0, 4))];

  static List<BoxShadow> raised(Brightness b) => b == Brightness.light
      ? const [BoxShadow(color: Color(0x1A116B4D), blurRadius: 24, offset: Offset(0, 8))]
      : const [BoxShadow(color: Color(0x4D000000), blurRadius: 24, offset: Offset(0, 8))];
}

/// Type scale (sizes in logical px). Line heights tuned for Arabic script.
abstract final class TypeScale {
  static const String family = 'IBMPlexSansArabic';
  static const double display = 32;
  static const double h1 = 26;
  static const double h2 = 22;
  static const double h3 = 18;
  static const double body = 16;
  static const double small = 14;
  static const double caption = 12;
}

/// Icon sizes (Lucide outline, stroke 2).
abstract final class IconSizes {
  static const double s = 16;
  static const double m = 20;
  static const double l = 24;
  static const double xl = 28;
}

/// Minimum interactive size.
abstract final class Touch {
  static const double min = 48;
}

/// Motion durations and curves (180–350 ms).
abstract final class Motion {
  static const Duration fast = Duration(milliseconds: 180);
  static const Duration base = Duration(milliseconds: 250);
  static const Duration slow = Duration(milliseconds: 350);
  static const Curve standard = Curves.easeOutCubic;
  static const Curve emphasized = Curves.easeInOutCubic;

  /// Honour the OS "reduce motion" setting.
  static Duration of(BuildContext context, Duration d) =>
      MediaQuery.maybeDisableAnimationsOf(context) == true ? Duration.zero : d;
}
