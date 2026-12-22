import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoPageTransitionsBuilder;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'tokens.dart';

/// Builds the light and dark [ThemeData] purely from design tokens.
abstract final class FayedTheme {
  static ThemeData light() => _build(FayedColors.light, Brightness.light);
  static ThemeData dark() => _build(FayedColors.dark, Brightness.dark);

  static TextTheme _text(FayedColors c) {
    TextStyle s(double size, FontWeight w, {double height = 1.6, Color? color}) => TextStyle(
          fontFamily: TypeScale.family,
          fontSize: size,
          fontWeight: w,
          height: height,
          color: color ?? c.textPrimary,
          letterSpacing: 0,
        );
    return TextTheme(
      displaySmall: s(TypeScale.display, FontWeight.w700, height: 1.35),
      headlineMedium: s(TypeScale.h1, FontWeight.w700, height: 1.4),
      headlineSmall: s(TypeScale.h2, FontWeight.w600, height: 1.45),
      titleLarge: s(TypeScale.h3, FontWeight.w600, height: 1.5),
      titleMedium: s(TypeScale.body, FontWeight.w600),
      titleSmall: s(TypeScale.small, FontWeight.w600),
      bodyLarge: s(TypeScale.body, FontWeight.w400, height: 1.7),
      bodyMedium: s(TypeScale.small, FontWeight.w400, height: 1.7),
      bodySmall: s(TypeScale.caption, FontWeight.w400, color: c.textSecondary),
      labelLarge: s(TypeScale.body, FontWeight.w600, height: 1.3),
      labelMedium: s(TypeScale.small, FontWeight.w500, height: 1.3),
      labelSmall: s(TypeScale.caption, FontWeight.w500, height: 1.3),
    );
  }

  static ThemeData _build(FayedColors c, Brightness b) {
    final text = _text(c);
    final scheme = ColorScheme(
      brightness: b,
      primary: c.primary,
      onPrimary: c.onPrimary,
      primaryContainer: c.primarySoft,
      onPrimaryContainer: c.textPrimary,
      secondary: c.primaryLight,
      onSecondary: c.onPrimary,
      tertiary: c.accent,
      onTertiary: const Color(0xFF172B24),
      error: c.error,
      onError: const Color(0xFFFFFFFF),
      errorContainer: c.errorSoft,
      onErrorContainer: c.error,
      surface: c.surface,
      onSurface: c.textPrimary,
      onSurfaceVariant: c.textSecondary,
      surfaceContainerLowest: c.background,
      surfaceContainerLow: c.surfaceMuted,
      surfaceContainer: c.surface,
      surfaceContainerHigh: c.surface,
      surfaceContainerHighest: c.surfaceMuted,
      outline: c.border,
      outlineVariant: c.border,
      shadow: const Color(0xFF000000),
      scrim: c.scrim,
      inverseSurface: c.textPrimary,
      onInverseSurface: c.background,
      inversePrimary: c.primarySoft,
    );

    OutlineInputBorder border(Color color, [double width = 1]) => OutlineInputBorder(
          borderRadius: Radii.inputR,
          borderSide: BorderSide(color: color, width: width),
        );

    final buttonShape = RoundedRectangleBorder(borderRadius: Radii.buttonR);
    const buttonSize = Size.fromHeight(Touch.min + 4);

    return ThemeData(
      useMaterial3: true,
      brightness: b,
      colorScheme: scheme,
      fontFamily: TypeScale.family,
      textTheme: text,
      scaffoldBackgroundColor: c.background,
      extensions: [c],
      splashFactory: InkSparkle.splashFactory,
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      appBarTheme: AppBarTheme(
        backgroundColor: c.background,
        foregroundColor: c.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: text.titleLarge,
        systemOverlayStyle: b == Brightness.light
            ? SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent)
            : SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      ),
      cardTheme: CardThemeData(
        color: c.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: Radii.cardR,
          side: BorderSide(color: c.border),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: c.primary,
          foregroundColor: c.onPrimary,
          disabledBackgroundColor: c.border,
          disabledForegroundColor: c.textSecondary,
          minimumSize: buttonSize,
          shape: buttonShape,
          textStyle: text.labelLarge,
          padding: const EdgeInsets.symmetric(horizontal: Space.x5),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: c.primary,
          minimumSize: buttonSize,
          shape: buttonShape,
          side: BorderSide(color: c.border, width: 1.5),
          textStyle: text.labelLarge,
          padding: const EdgeInsets.symmetric(horizontal: Space.x5),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: c.primary,
          minimumSize: const Size(Touch.min, Touch.min),
          shape: buttonShape,
          textStyle: text.labelMedium,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(Touch.min, Touch.min),
          foregroundColor: c.textPrimary,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: Space.x4, vertical: Space.x4),
        border: border(c.border),
        enabledBorder: border(c.border),
        focusedBorder: border(c.primary, 1.5),
        errorBorder: border(c.error),
        focusedErrorBorder: border(c.error, 1.5),
        disabledBorder: border(c.border),
        hintStyle: text.bodyMedium?.copyWith(color: c.textSecondary),
        labelStyle: text.bodyMedium?.copyWith(color: c.textSecondary),
        floatingLabelStyle: text.bodyMedium?.copyWith(color: c.primary),
        errorStyle: text.bodySmall?.copyWith(color: c.error),
        prefixIconColor: c.textSecondary,
        suffixIconColor: c.textSecondary,
        errorMaxLines: 3,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: c.surface,
        selectedColor: c.primarySoft,
        side: BorderSide(color: c.border),
        shape: RoundedRectangleBorder(borderRadius: Radii.smallR),
        labelStyle: text.labelMedium,
        padding: const EdgeInsets.symmetric(horizontal: Space.x3, vertical: Space.x2),
      ),
      dividerTheme: DividerThemeData(color: c.border, thickness: 1, space: 1),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: c.primarySoft,
        elevation: 0,
        height: 68,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (s) => text.labelSmall?.copyWith(
            color: s.contains(WidgetState.selected) ? c.primary : c.textSecondary,
            fontWeight: s.contains(WidgetState.selected) ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(
            size: IconSizes.l,
            color: s.contains(WidgetState.selected) ? c.primary : c.textSecondary,
          ),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: c.border,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.sheet)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: Radii.sheetR),
        titleTextStyle: text.titleLarge,
        contentTextStyle: text.bodyMedium,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: c.textPrimary,
        contentTextStyle: text.bodyMedium?.copyWith(color: c.background),
        shape: RoundedRectangleBorder(borderRadius: Radii.buttonR),
        insetPadding: const EdgeInsets.all(Space.x4),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        side: BorderSide(color: c.textSecondary, width: 1.5),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: c.primary, linearTrackColor: c.primarySoft),
      listTileTheme: ListTileThemeData(
        iconColor: c.textSecondary,
        textColor: c.textPrimary,
        minVerticalPadding: Space.x3,
        contentPadding: const EdgeInsets.symmetric(horizontal: Space.x4),
        shape: RoundedRectangleBorder(borderRadius: Radii.cardR),
      ),
      pageTransitionsTheme: PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
    );
  }
}

extension FayedThemeX on BuildContext {
  FayedColors get colors => Theme.of(this).extension<FayedColors>()!;
  TextTheme get text => Theme.of(this).textTheme;
}
