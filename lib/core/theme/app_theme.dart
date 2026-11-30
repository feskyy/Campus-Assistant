import 'package:flutter/material.dart';

import 'campus_tokens.dart';

class AppTheme {
  const AppTheme._();
  static ThemeData get light => _build(CampusTokens.light);
  static ThemeData get dark => _build(CampusTokens.dark);
  static ThemeData _build(CampusTokens tokens) {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: tokens.accent,
          brightness: tokens.isDark ? Brightness.dark : Brightness.light,
        ).copyWith(
          primary: tokens.accent,
          onPrimary: tokens.onAccent,
          primaryContainer: tokens.surface2,
          onPrimaryContainer: tokens.text,
          secondary: tokens.supportive,
          onSecondary: tokens.onSupportive,
          secondaryContainer: tokens.supportive,
          onSecondaryContainer: tokens.onSupportive,
          tertiary: tokens.accent,
          onTertiary: tokens.onAccent,
          tertiaryContainer: tokens.surface2,
          onTertiaryContainer: tokens.text,
          surface: tokens.surface,
          onSurface: tokens.text,
          onSurfaceVariant: tokens.readableSecondary,
          surfaceContainerLowest: tokens.background,
          surfaceContainerLow: tokens.surface,
          surfaceContainer: tokens.surface2,
          surfaceContainerHigh: tokens.surface2,
          surfaceContainerHighest: tokens.surface2,
          outline: tokens.outline,
          outlineVariant: tokens.border,
          error: tokens.error,
          onError: tokens.isDark ? tokens.background : tokens.surface,
          errorContainer: tokens.statusSurface(CampusStatusTone.error),
          onErrorContainer: tokens.error,
          surfaceTint: tokens.transparent,
        );
    TextStyle heading(
      double size,
      double height, [
      FontWeight weight = FontWeight.w700,
    ]) => TextStyle(
      fontFamily: CampusTokens.headingFont,
      fontFamilyFallback: CampusTokens.fontFallback,
      fontSize: size,
      fontWeight: weight,
      height: height,
      color: tokens.text,
    );
    TextStyle body(double size, double height, {bool quiet = false}) =>
        TextStyle(
          fontFamily: CampusTokens.bodyFont,
          fontSize: size,
          fontWeight: quiet ? FontWeight.w500 : FontWeight.w400,
          height: height,
          color: quiet ? tokens.muted : tokens.text,
        );
    final text = TextTheme(
      displaySmall: heading(32, 1.2, FontWeight.w400),
      headlineLarge: heading(32, 1.2),
      headlineMedium: heading(24, 1.25),
      headlineSmall: heading(24, 1.25),
      titleLarge: heading(24, 1.25),
      titleMedium: heading(16, 1.3),
      titleSmall: heading(15, 1.4, FontWeight.w600),
      bodyLarge: body(15, 1.5),
      bodyMedium: body(15, 1.5),
      bodySmall: body(13, 1.4, quiet: true),
      labelLarge: heading(15, 1.3, FontWeight.w500),
      labelMedium: body(13, 1.4, quiet: true),
      labelSmall: body(11, 1.3, quiet: true),
    );
    final tapSize = Size.square(tokens.tapExtent);
    final buttonPadding = EdgeInsets.symmetric(
      horizontal: tokens.space16,
      vertical: tokens.space8,
    );
    WidgetStateProperty<Color?> interaction(Color ink) =>
        WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) return null;
          if (states.contains(WidgetState.focused)) {
            return ink.withValues(alpha: 0.20);
          }
          if (states.contains(WidgetState.pressed)) {
            return ink.withValues(alpha: 0.18);
          }
          if (states.contains(WidgetState.hovered)) {
            return ink.withValues(alpha: 0.10);
          }
          return null;
        });
    final cardShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(tokens.cardRadius),
      side: tokens.cardBorder,
    );
    final pillShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(tokens.pillRadius),
    );
    final fieldBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(tokens.fieldRadius),
      borderSide: BorderSide(color: tokens.outline),
    );
    return ThemeData(
      useMaterial3: true,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      colorScheme: scheme,
      extensions: [tokens],
      fontFamily: CampusTokens.bodyFont,
      fontFamilyFallback: CampusTokens.fontFallback,
      iconTheme: IconThemeData(color: tokens.secondary, size: tokens.iconSize),
      textTheme: text,
      scaffoldBackgroundColor: tokens.background,
      appBarTheme: AppBarTheme(
        backgroundColor: tokens.background,
        foregroundColor: tokens.text,
        surfaceTintColor: tokens.transparent,
        elevation: tokens.flatElevation,
        scrolledUnderElevation: tokens.flatElevation,
        centerTitle: false,
        titleTextStyle: text.titleLarge,
        toolbarHeight: tokens.categoryDiameter,
      ),
      cardTheme: CardThemeData(
        color: tokens.surface,
        surfaceTintColor: tokens.transparent,
        elevation: tokens.cardElevation,
        shadowColor: tokens.shadow,
        margin: EdgeInsets.only(bottom: tokens.space16),
        shape: cardShape,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: tokens.surface,
        contentPadding: EdgeInsets.all(tokens.space16),
        hintStyle: text.bodyMedium?.copyWith(color: tokens.readableSecondary),
        border: fieldBorder,
        enabledBorder: fieldBorder,
        focusedBorder: fieldBorder.copyWith(
          borderSide: BorderSide(
            color: tokens.accent,
            width: tokens.focusWidth,
          ),
        ),
        errorBorder: fieldBorder.copyWith(
          borderSide: BorderSide(color: tokens.error),
        ),
        focusedErrorBorder: fieldBorder.copyWith(
          borderSide: BorderSide(color: tokens.error, width: tokens.focusWidth),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: tapSize,
          iconSize: tokens.iconSize,
        ).copyWith(overlayColor: interaction(tokens.accent)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: tapSize,
          padding: buttonPadding,
          shape: pillShape,
          textStyle: text.labelLarge,
        ).copyWith(overlayColor: interaction(tokens.onAccent)),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: tokens.surface,
          minimumSize: tapSize,
          padding: buttonPadding,
          shape: pillShape,
          side: BorderSide(color: tokens.accent),
          textStyle: text.labelLarge,
        ).copyWith(overlayColor: interaction(tokens.accent)),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: tapSize,
          padding: buttonPadding,
          textStyle: text.labelLarge,
        ).copyWith(overlayColor: interaction(tokens.accent)),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: tokens.surface,
        selectedColor: tokens.accent,
        side: BorderSide(color: tokens.border),
        shape: pillShape,
        labelStyle: WidgetStateTextStyle.resolveWith(
          (states) => text.labelMedium!.copyWith(
            color: states.contains(WidgetState.selected)
                ? tokens.onAccent
                : tokens.readableSecondary,
          ),
        ),
        padding: EdgeInsets.symmetric(
          horizontal: tokens.space4,
          vertical: tokens.space8,
        ),
        showCheckmark: false,
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(textStyle: WidgetStatePropertyAll(text.labelMedium)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: CampusTokens.charcoal,
        surfaceTintColor: tokens.transparent,
        height: tokens.categoryDiameter + tokens.space16,
        indicatorColor: CampusTokens.navigationSelected,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: tokens.iconSize,
            color: CampusTokens.navigationInk,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => text.labelSmall?.copyWith(
            color: CampusTokens.navigationInk,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
          ),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: tokens.surface,
        indicatorColor: tokens.accent,
        selectedIconTheme: IconThemeData(
          color: tokens.onAccent,
          size: tokens.iconSize,
        ),
        unselectedIconTheme: IconThemeData(
          color: tokens.secondary,
          size: tokens.iconSize,
        ),
        selectedLabelTextStyle: text.labelSmall?.copyWith(color: tokens.accent),
        unselectedLabelTextStyle: text.labelSmall?.copyWith(
          color: tokens.secondary,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: tokens.surface,
        surfaceTintColor: tokens.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(tokens.cardRadius),
          ),
          side: tokens.cardBorder,
        ),
        clipBehavior: Clip.antiAlias,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: tokens.accent,
        linearTrackColor: tokens.surface2,
        circularTrackColor: tokens.surface2,
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: tokens.surface,
        surfaceTintColor: tokens.transparent,
        shape: cardShape,
        headerBackgroundColor: tokens.surface2,
        headerForegroundColor: tokens.text,
      ),
      dividerTheme: DividerThemeData(
        color: tokens.border,
        thickness: tokens.hairline,
        space: tokens.hairline,
      ),
      listTileTheme: ListTileThemeData(
        contentPadding: EdgeInsets.symmetric(
          horizontal: tokens.space16,
          vertical: tokens.space4,
        ),
        iconColor: tokens.secondary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(tokens.fieldRadius),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: tokens.surface,
        surfaceTintColor: tokens.transparent,
        shape: cardShape,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: cardShape,
      ),
    );
  }
}
