import 'package:flutter/material.dart';

enum CampusStatusTone { success, warning, error, info, neutral }

@immutable
class CampusTokens extends ThemeExtension<CampusTokens> {
  const CampusTokens({
    required this.isDark,
    required this.background,
    required this.surface,
    required this.surface2,
    required this.border,
    required this.text,
    required this.secondary,
    required this.muted,
    required this.accent,
    required this.onAccent,
    required this.heroStart,
    required this.heroEnd,
    required this.success,
    required this.warning,
    required this.error,
    required this.info,
    this.cardRadius = defaultCardRadius,
    this.fieldRadius = 16,
    this.pillRadius = 999,
    this.space4 = 4,
    this.space8 = 8,
    this.space16 = 16,
    this.space24 = sectionGap,
  });
  final bool isDark;
  final Color background,
      surface,
      surface2,
      border,
      text,
      secondary,
      muted,
      accent,
      onAccent;
  final Color success, warning, error, info, heroStart, heroEnd;
  final double cardRadius,
      fieldRadius,
      pillRadius,
      space4,
      space8,
      space16,
      space24;
  static const navy = Color(0xFF151632);
  static const purple = Color(0xFF8978EB);
  static const lavender = Color(0xFFEAE1F7);
  static const iceBlue = Color(0xFFDCEAF9);
  static const mint = Color(0xFFCFE5E1);
  static const pink = Color(0xFFFAD8E8);
  static const periwinkle = Color(0xFFCBC6FA);
  static const charcoal = Color(0xFF27272B);
  static const navigationInk = Color(0xFFF8F4FD);
  static const navigationSelected = Color(0xFF6755BD);
  Color get taskSurface => isDark ? const Color(0xFF382840) : pink;
  static const headingFont = 'Poppins';
  static const bodyFont = 'Inter';
  static const fontFallback = [bodyFont];
  static const standardMotion = Duration(milliseconds: 180);
  static const pageWidth = 800.0;
  static const sectionHeadingSize = 18.0;
  static const defaultCardRadius = 24.0;
  static const defaultHeroRadius = 28.0;
  static const defaultPageInset = 20.0;
  static const sectionGap = 24.0;

  static const light = CampusTokens(
    isDark: false,
    background: Color(0xFFF5F5FA),
    surface: Color(0xFFFFFFFF),
    surface2: Color(0xFFF2EDF8),
    border: Color(0xFFDED6E8),
    text: navy,
    secondary: Color(0xFF514861),
    muted: Color(0xFF61566E),
    accent: Color(0xFF5B46A6),
    onAccent: Color(0xFFFFFFFF),
    heroStart: lavender,
    heroEnd: iceBlue,
    success: Color(0xFF196341),
    warning: Color(0xFF79490D),
    error: Color(0xFF9F344C),
    info: Color(0xFF265D79),
  );
  static const dark = CampusTokens(
    isDark: true,
    background: navy,
    surface: Color(0xFF201F3B),
    surface2: Color(0xFF2C284A),
    border: Color(0xFF494361),
    text: Color(0xFFF8F4FD),
    secondary: Color(0xFFD2C7E1),
    muted: Color(0xFFB4A8C6),
    accent: Color(0xFFC8A9F3),
    onAccent: navy,
    heroStart: Color(0xFF352A53),
    heroEnd: Color(0xFF223649),
    success: Color(0xFF91D8B3),
    warning: Color(0xFFFFCB84),
    error: Color(0xFFFFA8BB),
    info: Color(0xFF9AD6EF),
  );
  static CampusTokens of(BuildContext context) =>
      Theme.of(context).extension<CampusTokens>() ??
      (Theme.of(context).brightness == Brightness.dark ? dark : light);
  Color get transparent => const Color(0x00000000);
  Color get photoInk => const Color(0xFF000000);
  Color get photoText => const Color(0xFFFFFFFF);
  Color get photoControl => photoInk.withValues(alpha: 0.72);
  Color get photoOverlay => photoInk.withValues(alpha: isDark ? 0.10 : 0);
  Color get readableSecondary => secondary;
  Color get supportive => isDark ? const Color(0xFF334B63) : iceBlue;
  Color get onSupportive => isDark ? text : info;
  Color get readableSupportive => success;
  Color get outline => muted;
  Color get shadow => photoInk.withValues(alpha: isDark ? 0 : 0.06);
  double get flatElevation => 0;
  double get cardElevation => isDark ? flatElevation : 1;
  double get iconSize => 24;
  double get smallIconSize => 20;
  double get focusWidth => 2;
  double get heroRadius => defaultHeroRadius;
  double get pageInset => defaultPageInset;

  Color statusColor(CampusStatusTone tone) => switch (tone) {
    CampusStatusTone.success => success,
    CampusStatusTone.warning => warning,
    CampusStatusTone.error => error,
    CampusStatusTone.info => info,
    CampusStatusTone.neutral => muted,
  };

  Color statusSurface(CampusStatusTone tone) =>
      Color.alphaBlend(statusColor(tone).withValues(alpha: 0.09), surface);

  Duration motionDuration(BuildContext context) =>
      (MediaQuery.maybeDisableAnimationsOf(context) ??
          WidgetsBinding
              .instance
              .platformDispatcher
              .accessibilityFeatures
              .disableAnimations)
      ? Duration.zero
      : standardMotion;
  Color get onStatus => const Color(0xFF08142E);
  TextStyle get sectionStyle => TextStyle(
    fontFamily: headingFont,
    fontFamilyFallback: fontFallback,
    fontSize: sectionHeadingSize,
    fontWeight: FontWeight.w700,
    height: 1.3,
    color: text,
  );
  double get wideBreakpoint => 840;
  double get statRowBreakpoint => 600;
  double get compactListingWidth => 280;
  double get listingWidth => 320;
  double get compactBreakpoint => 400;
  double get categoryDiameter => 64;
  double get tapExtent => 48;
  double get hairline => 1;
  List<BoxShadow> get shadows => isDark
      ? const []
      : [
          BoxShadow(
            color: photoInk.withValues(alpha: 0.06),
            blurRadius: space24,
            offset: Offset(0, space8),
          ),
        ];
  BorderSide get cardBorder =>
      isDark ? BorderSide(color: border, width: hairline) : BorderSide.none;
  LinearGradient get heroGradient => LinearGradient(
    colors: [heroStart, heroEnd],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  @override
  CampusTokens copyWith({
    bool? isDark,
    Color? background,
    Color? surface,
    Color? surface2,
    Color? border,
    Color? text,
    Color? secondary,
    Color? muted,
    Color? accent,
    Color? onAccent,
    Color? success,
    Color? warning,
    Color? error,
    Color? info,
    Color? heroStart,
    Color? heroEnd,
    double? cardRadius,
    double? fieldRadius,
    double? pillRadius,
    double? space4,
    double? space8,
    double? space16,
    double? space24,
  }) => CampusTokens(
    isDark: isDark ?? this.isDark,
    background: background ?? this.background,
    surface: surface ?? this.surface,
    surface2: surface2 ?? this.surface2,
    border: border ?? this.border,
    text: text ?? this.text,
    secondary: secondary ?? this.secondary,
    muted: muted ?? this.muted,
    accent: accent ?? this.accent,
    onAccent: onAccent ?? this.onAccent,
    success: success ?? this.success,
    warning: warning ?? this.warning,
    error: error ?? this.error,
    info: info ?? this.info,
    heroStart: heroStart ?? this.heroStart,
    heroEnd: heroEnd ?? this.heroEnd,
    cardRadius: cardRadius ?? this.cardRadius,
    fieldRadius: fieldRadius ?? this.fieldRadius,
    pillRadius: pillRadius ?? this.pillRadius,
    space4: space4 ?? this.space4,
    space8: space8 ?? this.space8,
    space16: space16 ?? this.space16,
    space24: space24 ?? this.space24,
  );
  @override
  CampusTokens lerp(covariant CampusTokens? other, double t) {
    if (other == null) {
      return this;
    }
    double mix(double a, double b) => a + (b - a) * t;
    return CampusTokens(
      isDark: t < 0.5 ? isDark : other.isDark,
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surface2: Color.lerp(surface2, other.surface2, t)!,
      border: Color.lerp(border, other.border, t)!,
      text: Color.lerp(text, other.text, t)!,
      secondary: Color.lerp(secondary, other.secondary, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      error: Color.lerp(error, other.error, t)!,
      info: Color.lerp(info, other.info, t)!,
      heroStart: Color.lerp(heroStart, other.heroStart, t)!,
      heroEnd: Color.lerp(heroEnd, other.heroEnd, t)!,
      cardRadius: mix(cardRadius, other.cardRadius),
      fieldRadius: mix(fieldRadius, other.fieldRadius),
      pillRadius: mix(pillRadius, other.pillRadius),
      space4: mix(space4, other.space4),
      space8: mix(space8, other.space8),
      space16: mix(space16, other.space16),
      space24: mix(space24, other.space24),
    );
  }
}
