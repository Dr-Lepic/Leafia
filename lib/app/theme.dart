import 'package:material_ui/material_ui.dart';

/// Color tokens for the Leafwise Botanical design system (`DESIGN.md`).
abstract final class LeafiaColors {
  static const Color forestGreen = Color(0xFF2D5A43);
  static const Color onForestGreen = Color(0xFFFFFFFF);
  static const Color forestGreenLip = Color(0xFF1D3C2C);

  static const Color sageTint = Color(0xFFEBF3EB);
  static const Color onSageTint = Color(0xFF224F39);
  static const Color sageBorder = Color(0xFFC0C9C1);

  static const Color terracottaClay = Color(0xFFC86D51);
  static const Color onTerracottaClay = Color(0xFF3A0A00);
  static const Color terracottaDeep = Color(0xFFA64B31);
  static const Color onTerracottaDeep = Color(0xFFFFFFFF);
  static const Color terracottaLip = Color(0xFF7D341E);
  static const Color terracottaTint = Color(0xFFFFEDE8);
  static const Color onTerracottaTint = Color(0xFF793019);

  static const Color waterBlue = Color(0xFF3B9ED8);
  static const Color onWaterBlue = Color(0xFF001E2F);
  static const Color waterBlueDeep = Color(0xFF1E7CB5);
  static const Color onWaterBlueDeep = Color(0xFFFFFFFF);
  static const Color waterBlueLip = Color(0xFF155882);
  static const Color waterTint = Color(0xFFE5F2FF);
  static const Color onWaterTint = Color(0xFF004C6E);

  static const Color sunAmber = Color(0xFFE09624);

  static const Color creamCanvas = Color(0xFFF7F6F1);
  static const Color onCreamCanvas = Color(0xFF1B1C19);
  static const Color surfaceCard = Color(0xFFFFFFFF);
  static const Color onSurfaceCard = Color(0xFF1B1C19);
  static const Color surfaceSubtle = Color(0xFFF2F1EC);
  static const Color onSurfaceSubtle = Color(0xFF414943);
  static const Color textMuted = Color(0xFF58605A);
  static const Color outlineSubtle = Color(0xFFE3E3DE);

  static const Color successLeaf = Color(0xFF3A674F);
  static const Color onSuccessLeaf = Color(0xFFFFFFFF);
}

/// Dark Botanical color tokens for `LeafiaTheme.dark()`.
abstract final class LeafiaDarkColors {
  static const Color canvas = Color(0xFF141816);
  static const Color onCanvas = Color(0xFFF2F1EC);
  static const Color surfaceCard = Color(0xFF1C221F);
  static const Color onSurfaceCard = Color(0xFFF2F1EC);
  static const Color surfaceSubtle = Color(0xFF252D29);
  static const Color onSurfaceSubtle = Color(0xFFD5DDD8);
  static const Color textMuted = Color(0xFFA8B3AC);
  static const Color outlineSubtle = Color(0xFF313B35);
  static const Color sageBorder = Color(0xFF3E4D45);

  static const Color forestGreen = Color(0xFF68B48B);
  static const Color onForestGreen = Color(0xFF0A2418);
  static const Color forestGreenLip = Color(0xFF458262);
  static const Color sageTint = Color(0xFF213B2E);
  static const Color onSageTint = Color(0xFFD5EFE0);

  static const Color terracottaClay = Color(0xFFE08A6E);
  static const Color onTerracottaClay = Color(0xFF331108);
  static const Color terracottaLip = Color(0xFFB0634A);
  static const Color terracottaTint = Color(0xFF45261D);
  static const Color onTerracottaTint = Color(0xFFFAD8CC);

  static const Color waterBlue = Color(0xFF62B8EA);
  static const Color onWaterBlue = Color(0xFF062030);
  static const Color waterBlueLip = Color(0xFF3E8BB8);
  static const Color waterTint = Color(0xFF19364A);
  static const Color onWaterTint = Color(0xFFD0ECFC);

  static const Color sunAmber = Color(0xFFF0AC42);
  static const Color successLeaf = Color(0xFF68B48B);
  static const Color onSuccessLeaf = Color(0xFF0A2418);
}

/// Theme-aware semantic color & shadow palette registered as a [ThemeExtension]
/// on both [LeafiaTheme.light] and [LeafiaTheme.dark].
@immutable
class LeafiaPalette extends ThemeExtension<LeafiaPalette> {
  const LeafiaPalette({
    required this.isDark,
    required this.forestGreen,
    required this.onForestGreen,
    required this.forestGreenLip,
    required this.sageTint,
    required this.onSageTint,
    required this.sageBorder,
    required this.terracottaClay,
    required this.onTerracottaClay,
    required this.terracottaDeep,
    required this.onTerracottaDeep,
    required this.terracottaLip,
    required this.terracottaTint,
    required this.onTerracottaTint,
    required this.waterBlue,
    required this.onWaterBlue,
    required this.waterBlueDeep,
    required this.onWaterBlueDeep,
    required this.waterBlueLip,
    required this.waterTint,
    required this.onWaterTint,
    required this.sunAmber,
    required this.canvas,
    required this.onCanvas,
    required this.surfaceCard,
    required this.onSurfaceCard,
    required this.surfaceSubtle,
    required this.onSurfaceSubtle,
    required this.textMuted,
    required this.outlineSubtle,
    required this.successLeaf,
    required this.onSuccessLeaf,
    required this.waterWaveFill,
    required this.feedWaveFill,
    required this.photoScrim,
    required this.cardShadow,
    required this.pillShadow,
    required this.navBarShadow,
    required this.subtleShadow,
    required this.avatarShadow,
  });

  factory LeafiaPalette.light() => const LeafiaPalette(
    isDark: false,
    forestGreen: LeafiaColors.forestGreen,
    onForestGreen: LeafiaColors.onForestGreen,
    forestGreenLip: LeafiaColors.forestGreenLip,
    sageTint: LeafiaColors.sageTint,
    onSageTint: LeafiaColors.onSageTint,
    sageBorder: LeafiaColors.sageBorder,
    terracottaClay: LeafiaColors.terracottaClay,
    onTerracottaClay: LeafiaColors.onTerracottaClay,
    terracottaDeep: LeafiaColors.terracottaDeep,
    onTerracottaDeep: LeafiaColors.onTerracottaDeep,
    terracottaLip: LeafiaColors.terracottaLip,
    terracottaTint: LeafiaColors.terracottaTint,
    onTerracottaTint: LeafiaColors.onTerracottaTint,
    waterBlue: LeafiaColors.waterBlue,
    onWaterBlue: LeafiaColors.onWaterBlue,
    waterBlueDeep: LeafiaColors.waterBlueDeep,
    onWaterBlueDeep: LeafiaColors.onWaterBlueDeep,
    waterBlueLip: LeafiaColors.waterBlueLip,
    waterTint: LeafiaColors.waterTint,
    onWaterTint: LeafiaColors.onWaterTint,
    sunAmber: LeafiaColors.sunAmber,
    canvas: LeafiaColors.creamCanvas,
    onCanvas: LeafiaColors.onCreamCanvas,
    surfaceCard: LeafiaColors.surfaceCard,
    onSurfaceCard: LeafiaColors.onSurfaceCard,
    surfaceSubtle: LeafiaColors.surfaceSubtle,
    onSurfaceSubtle: LeafiaColors.onSurfaceSubtle,
    textMuted: LeafiaColors.textMuted,
    outlineSubtle: LeafiaColors.outlineSubtle,
    successLeaf: LeafiaColors.successLeaf,
    onSuccessLeaf: LeafiaColors.onSuccessLeaf,
    waterWaveFill: Color(0x59E5F2FF),
    feedWaveFill: Color(0x47EBF3EB),
    photoScrim: LeafiaColors.onCreamCanvas,
    cardShadow: LeafiaShadows.card,
    pillShadow: LeafiaShadows.pill,
    navBarShadow: LeafiaShadows.navBar,
    subtleShadow: LeafiaShadows.subtle,
    avatarShadow: LeafiaShadows.avatar,
  );

  factory LeafiaPalette.dark() => const LeafiaPalette(
    isDark: true,
    forestGreen: LeafiaDarkColors.forestGreen,
    onForestGreen: LeafiaDarkColors.onForestGreen,
    forestGreenLip: LeafiaDarkColors.forestGreenLip,
    sageTint: LeafiaDarkColors.sageTint,
    onSageTint: LeafiaDarkColors.onSageTint,
    sageBorder: LeafiaDarkColors.sageBorder,
    terracottaClay: LeafiaDarkColors.terracottaClay,
    onTerracottaClay: LeafiaDarkColors.onTerracottaClay,
    terracottaDeep: LeafiaDarkColors.terracottaClay,
    onTerracottaDeep: LeafiaDarkColors.onTerracottaClay,
    terracottaLip: LeafiaDarkColors.terracottaLip,
    terracottaTint: LeafiaDarkColors.terracottaTint,
    onTerracottaTint: LeafiaDarkColors.onTerracottaTint,
    waterBlue: LeafiaDarkColors.waterBlue,
    onWaterBlue: LeafiaDarkColors.onWaterBlue,
    waterBlueDeep: LeafiaDarkColors.waterBlue,
    onWaterBlueDeep: LeafiaDarkColors.onWaterBlue,
    waterBlueLip: LeafiaDarkColors.waterBlueLip,
    waterTint: LeafiaDarkColors.waterTint,
    onWaterTint: LeafiaDarkColors.onWaterTint,
    sunAmber: LeafiaDarkColors.sunAmber,
    canvas: LeafiaDarkColors.canvas,
    onCanvas: LeafiaDarkColors.onCanvas,
    surfaceCard: LeafiaDarkColors.surfaceCard,
    onSurfaceCard: LeafiaDarkColors.onSurfaceCard,
    surfaceSubtle: LeafiaDarkColors.surfaceSubtle,
    onSurfaceSubtle: LeafiaDarkColors.onSurfaceSubtle,
    textMuted: LeafiaDarkColors.textMuted,
    outlineSubtle: LeafiaDarkColors.outlineSubtle,
    successLeaf: LeafiaDarkColors.successLeaf,
    onSuccessLeaf: LeafiaDarkColors.onSuccessLeaf,
    waterWaveFill: Color(0x57D0ECFC),
    feedWaveFill: Color(0x4DD5EFE0),
    photoScrim: Color(0xFF0A0E0C),
    cardShadow: <BoxShadow>[],
    pillShadow: <BoxShadow>[],
    navBarShadow: LeafiaShadows.navBarDark,
    subtleShadow: <BoxShadow>[],
    avatarShadow: LeafiaShadows.avatarDark,
  );

  /// Resolves the active [LeafiaPalette] from [context], gracefully falling
  /// back to [LeafiaPalette.dark] or [LeafiaPalette.light] when a widget is
  /// mounted under a bare `MaterialApp` without explicit Leafia extensions.
  static LeafiaPalette of(BuildContext context) {
    final theme = Theme.of(context);
    final ext = theme.extension<LeafiaPalette>();
    if (ext != null) return ext;
    return theme.brightness == Brightness.dark
        ? LeafiaPalette.dark()
        : LeafiaPalette.light();
  }

  final bool isDark;
  final Color forestGreen;
  final Color onForestGreen;
  final Color forestGreenLip;
  final Color sageTint;
  final Color onSageTint;
  final Color sageBorder;
  final Color terracottaClay;
  final Color onTerracottaClay;
  final Color terracottaDeep;
  final Color onTerracottaDeep;
  final Color terracottaLip;
  final Color terracottaTint;
  final Color onTerracottaTint;
  final Color waterBlue;
  final Color onWaterBlue;
  final Color waterBlueDeep;
  final Color onWaterBlueDeep;
  final Color waterBlueLip;
  final Color waterTint;
  final Color onWaterTint;
  final Color sunAmber;
  final Color canvas;
  final Color onCanvas;
  final Color surfaceCard;
  final Color onSurfaceCard;
  final Color surfaceSubtle;
  final Color onSurfaceSubtle;
  final Color textMuted;
  final Color outlineSubtle;
  final Color successLeaf;
  final Color onSuccessLeaf;
  final Color waterWaveFill;
  final Color feedWaveFill;
  final Color photoScrim;
  final List<BoxShadow> cardShadow;
  final List<BoxShadow> pillShadow;
  final List<BoxShadow> navBarShadow;
  final List<BoxShadow> subtleShadow;
  final List<BoxShadow> avatarShadow;

  /// Botanical sage hairline applied to elevated cards in dark mode so surfaces
  /// separate crisply from the deep conservatory canvas without drop shadows.
  Border? get cardBorder => isDark ? Border.all(color: sageBorder) : null;

  @override
  LeafiaPalette copyWith({
    bool? isDark,
    Color? forestGreen,
    Color? onForestGreen,
    Color? forestGreenLip,
    Color? sageTint,
    Color? onSageTint,
    Color? sageBorder,
    Color? terracottaClay,
    Color? onTerracottaClay,
    Color? terracottaDeep,
    Color? onTerracottaDeep,
    Color? terracottaLip,
    Color? terracottaTint,
    Color? onTerracottaTint,
    Color? waterBlue,
    Color? onWaterBlue,
    Color? waterBlueDeep,
    Color? onWaterBlueDeep,
    Color? waterBlueLip,
    Color? waterTint,
    Color? onWaterTint,
    Color? sunAmber,
    Color? canvas,
    Color? onCanvas,
    Color? surfaceCard,
    Color? onSurfaceCard,
    Color? surfaceSubtle,
    Color? onSurfaceSubtle,
    Color? textMuted,
    Color? outlineSubtle,
    Color? successLeaf,
    Color? onSuccessLeaf,
    Color? waterWaveFill,
    Color? feedWaveFill,
    Color? photoScrim,
    List<BoxShadow>? cardShadow,
    List<BoxShadow>? pillShadow,
    List<BoxShadow>? navBarShadow,
    List<BoxShadow>? subtleShadow,
    List<BoxShadow>? avatarShadow,
  }) {
    return LeafiaPalette(
      isDark: isDark ?? this.isDark,
      forestGreen: forestGreen ?? this.forestGreen,
      onForestGreen: onForestGreen ?? this.onForestGreen,
      forestGreenLip: forestGreenLip ?? this.forestGreenLip,
      sageTint: sageTint ?? this.sageTint,
      onSageTint: onSageTint ?? this.onSageTint,
      sageBorder: sageBorder ?? this.sageBorder,
      terracottaClay: terracottaClay ?? this.terracottaClay,
      onTerracottaClay: onTerracottaClay ?? this.onTerracottaClay,
      terracottaDeep: terracottaDeep ?? this.terracottaDeep,
      onTerracottaDeep: onTerracottaDeep ?? this.onTerracottaDeep,
      terracottaLip: terracottaLip ?? this.terracottaLip,
      terracottaTint: terracottaTint ?? this.terracottaTint,
      onTerracottaTint: onTerracottaTint ?? this.onTerracottaTint,
      waterBlue: waterBlue ?? this.waterBlue,
      onWaterBlue: onWaterBlue ?? this.onWaterBlue,
      waterBlueDeep: waterBlueDeep ?? this.waterBlueDeep,
      onWaterBlueDeep: onWaterBlueDeep ?? this.onWaterBlueDeep,
      waterBlueLip: waterBlueLip ?? this.waterBlueLip,
      waterTint: waterTint ?? this.waterTint,
      onWaterTint: onWaterTint ?? this.onWaterTint,
      sunAmber: sunAmber ?? this.sunAmber,
      canvas: canvas ?? this.canvas,
      onCanvas: onCanvas ?? this.onCanvas,
      surfaceCard: surfaceCard ?? this.surfaceCard,
      onSurfaceCard: onSurfaceCard ?? this.onSurfaceCard,
      surfaceSubtle: surfaceSubtle ?? this.surfaceSubtle,
      onSurfaceSubtle: onSurfaceSubtle ?? this.onSurfaceSubtle,
      textMuted: textMuted ?? this.textMuted,
      outlineSubtle: outlineSubtle ?? this.outlineSubtle,
      successLeaf: successLeaf ?? this.successLeaf,
      onSuccessLeaf: onSuccessLeaf ?? this.onSuccessLeaf,
      waterWaveFill: waterWaveFill ?? this.waterWaveFill,
      feedWaveFill: feedWaveFill ?? this.feedWaveFill,
      photoScrim: photoScrim ?? this.photoScrim,
      cardShadow: cardShadow ?? this.cardShadow,
      pillShadow: pillShadow ?? this.pillShadow,
      navBarShadow: navBarShadow ?? this.navBarShadow,
      subtleShadow: subtleShadow ?? this.subtleShadow,
      avatarShadow: avatarShadow ?? this.avatarShadow,
    );
  }

  @override
  LeafiaPalette lerp(covariant ThemeExtension<LeafiaPalette>? other, double t) {
    if (other is! LeafiaPalette) return this;
    return LeafiaPalette(
      isDark: t < 0.5 ? isDark : other.isDark,
      forestGreen: Color.lerp(forestGreen, other.forestGreen, t)!,
      onForestGreen: Color.lerp(onForestGreen, other.onForestGreen, t)!,
      forestGreenLip: Color.lerp(forestGreenLip, other.forestGreenLip, t)!,
      sageTint: Color.lerp(sageTint, other.sageTint, t)!,
      onSageTint: Color.lerp(onSageTint, other.onSageTint, t)!,
      sageBorder: Color.lerp(sageBorder, other.sageBorder, t)!,
      terracottaClay: Color.lerp(terracottaClay, other.terracottaClay, t)!,
      onTerracottaClay: Color.lerp(
        onTerracottaClay,
        other.onTerracottaClay,
        t,
      )!,
      terracottaDeep: Color.lerp(terracottaDeep, other.terracottaDeep, t)!,
      onTerracottaDeep: Color.lerp(
        onTerracottaDeep,
        other.onTerracottaDeep,
        t,
      )!,
      terracottaLip: Color.lerp(terracottaLip, other.terracottaLip, t)!,
      terracottaTint: Color.lerp(terracottaTint, other.terracottaTint, t)!,
      onTerracottaTint: Color.lerp(
        onTerracottaTint,
        other.onTerracottaTint,
        t,
      )!,
      waterBlue: Color.lerp(waterBlue, other.waterBlue, t)!,
      onWaterBlue: Color.lerp(onWaterBlue, other.onWaterBlue, t)!,
      waterBlueDeep: Color.lerp(waterBlueDeep, other.waterBlueDeep, t)!,
      onWaterBlueDeep: Color.lerp(onWaterBlueDeep, other.onWaterBlueDeep, t)!,
      waterBlueLip: Color.lerp(waterBlueLip, other.waterBlueLip, t)!,
      waterTint: Color.lerp(waterTint, other.waterTint, t)!,
      onWaterTint: Color.lerp(onWaterTint, other.onWaterTint, t)!,
      sunAmber: Color.lerp(sunAmber, other.sunAmber, t)!,
      canvas: Color.lerp(canvas, other.canvas, t)!,
      onCanvas: Color.lerp(onCanvas, other.onCanvas, t)!,
      surfaceCard: Color.lerp(surfaceCard, other.surfaceCard, t)!,
      onSurfaceCard: Color.lerp(onSurfaceCard, other.onSurfaceCard, t)!,
      surfaceSubtle: Color.lerp(surfaceSubtle, other.surfaceSubtle, t)!,
      onSurfaceSubtle: Color.lerp(onSurfaceSubtle, other.onSurfaceSubtle, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      outlineSubtle: Color.lerp(outlineSubtle, other.outlineSubtle, t)!,
      successLeaf: Color.lerp(successLeaf, other.successLeaf, t)!,
      onSuccessLeaf: Color.lerp(onSuccessLeaf, other.onSuccessLeaf, t)!,
      waterWaveFill: Color.lerp(waterWaveFill, other.waterWaveFill, t)!,
      feedWaveFill: Color.lerp(feedWaveFill, other.feedWaveFill, t)!,
      photoScrim: Color.lerp(photoScrim, other.photoScrim, t)!,
      cardShadow: t < 0.5 ? cardShadow : other.cardShadow,
      pillShadow: t < 0.5 ? pillShadow : other.pillShadow,
      navBarShadow: t < 0.5 ? navBarShadow : other.navBarShadow,
      subtleShadow: t < 0.5 ? subtleShadow : other.subtleShadow,
      avatarShadow: t < 0.5 ? avatarShadow : other.avatarShadow,
    );
  }
}

/// Convenience getter for resolving [LeafiaPalette] from any [BuildContext].
extension LeafiaThemeContext on BuildContext {
  LeafiaPalette get leafia => LeafiaPalette.of(this);
}

/// Typography tokens anchored to `Plus Jakarta Sans`.
///
/// Colors are intentionally omitted on these base styles so `Text` widgets
/// automatically inherit light/dark foregrounds from `ThemeData.textTheme`
/// unless explicitly tinted with `context.leafia`.
abstract final class LeafiaTypography {
  static const String fontFamily = 'Plus Jakarta Sans';

  static const TextStyle headlineLg = TextStyle(
    fontFamily: fontFamily,
    fontSize: 34,
    fontWeight: FontWeight.w800,
    height: 40 / 34,
    letterSpacing: -0.5,
  );

  static const TextStyle headlineLgMobile = TextStyle(
    fontFamily: fontFamily,
    fontSize: 26,
    fontWeight: FontWeight.w800,
    height: 32 / 26,
    letterSpacing: -0.4,
  );

  static const TextStyle headlineMd = TextStyle(
    fontFamily: fontFamily,
    fontSize: 20,
    fontWeight: FontWeight.w700,
    height: 26 / 20,
    letterSpacing: -0.2,
  );

  static const TextStyle titleMd = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w700,
    height: 22 / 16,
    letterSpacing: -0.1,
  );

  static const TextStyle bodyMd = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    height: 20 / 14,
    letterSpacing: 0,
  );

  static const TextStyle bodySm = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    height: 16 / 12,
    letterSpacing: 0,
  );

  static const TextStyle labelLg = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w700,
    height: 18 / 14,
    letterSpacing: 0.1,
  );

  static const TextStyle labelSm = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w600,
    height: 16 / 12,
    letterSpacing: 0.1,
  );

  /// Herbarium-style botanical binomial role for Latin species names.
  static const TextStyle speciesItalic = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    fontStyle: FontStyle.italic,
    height: 20 / 14,
    letterSpacing: 0.1,
  );

  /// Applies `FontFeature.tabularFigures()` for counts, dates, temps, and pot sizes.
  static TextStyle tabular(TextStyle style) =>
      style.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
}

/// Spacing rhythm tokens from `DESIGN.md`.
abstract final class LeafiaSpacing {
  static const double gutterXs = 4;
  static const double gutterSm = 8;
  static const double gutterMd = 12;
  static const double gutterLg = 16;
  static const double gutterXl = 20;
  static const double section = 24;
  static const double pageMargin = 16;

  /// Comfortable single-column reading/operating max width on tablets & desktops.
  static const double maxContentWidth = 760;

  /// Optimal centered measure (~45–55ch) for empty-state & guidance prose.
  static const double maxEmptyProseWidth = 380;
}

/// Corner radius tokens from `DESIGN.md`.
abstract final class LeafiaRadii {
  static const double sm = 8;
  static const double base = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double full = 9999;

  static final BorderRadius borderSm = BorderRadius.circular(sm);
  static final BorderRadius borderBase = BorderRadius.circular(base);
  static final BorderRadius borderMd = BorderRadius.circular(md);
  static final BorderRadius borderLg = BorderRadius.circular(lg);
  static final BorderRadius borderXl = BorderRadius.circular(xl);
  static final BorderRadius borderFull = BorderRadius.circular(full);
}

/// Warm, low-opacity ambient shadows from `DESIGN.md`.
abstract final class LeafiaShadows {
  static const List<BoxShadow> card = [
    BoxShadow(
      color: Color(0x0F1B1C19),
      blurRadius: 20,
      spreadRadius: -4,
      offset: Offset(0, 6),
    ),
    BoxShadow(
      color: Color(0x0A1B1C19),
      blurRadius: 6,
      spreadRadius: -1,
      offset: Offset(0, 2),
    ),
  ];

  static const List<BoxShadow> pill = [
    BoxShadow(
      color: Color(0x0D1B1C19),
      blurRadius: 12,
      spreadRadius: -2,
      offset: Offset(0, 4),
    ),
  ];

  static const List<BoxShadow> navBar = [
    BoxShadow(
      color: Color(0x1A1B1C19),
      blurRadius: 24,
      spreadRadius: -4,
      offset: Offset(0, 8),
    ),
  ];

  static const List<BoxShadow> navBarDark = [
    BoxShadow(
      color: Color(0x52000000),
      blurRadius: 24,
      spreadRadius: -4,
      offset: Offset(0, 8),
    ),
  ];

  static const List<BoxShadow> subtle = [
    BoxShadow(
      color: Color(0x0A1B1C19),
      blurRadius: 10,
      spreadRadius: -2,
      offset: Offset(0, 2),
    ),
  ];

  static const List<BoxShadow> avatar = [
    BoxShadow(
      color: Color(0x141B1C19),
      blurRadius: 4,
      offset: Offset(0, 1),
    ),
  ];

  static const List<BoxShadow> avatarDark = [
    BoxShadow(
      color: Color(0x40000000),
      blurRadius: 4,
      offset: Offset(0, 1),
    ),
  ];
}

/// Motion timing and easing tokens from `DESIGN.md` and `PROJECT_SPEC.md`.
abstract final class LeafiaMotion {
  static const Duration tapPressDuration = Duration(milliseconds: 120);
  static const Curve tapPressCurve = Cubic(0.2, 0.0, 0.0, 1.0);

  static const Duration waterFillDuration = Duration(milliseconds: 450);
  static const Curve waterFillCurve = Cubic(0.22, 1.0, 0.36, 1.0);

  static const Duration holdToActDuration = Duration(milliseconds: 850);

  static const Duration accordionToggleDuration = Duration(milliseconds: 220);
  static const Curve accordionToggleCurve = Cubic(0.2, 0.0, 0.0, 1.0);

  /// Crisp exit collapse after a care task is logged or snoozed.
  static const Duration taskExitDuration = Duration(milliseconds: 220);
  static const Curve taskExitCurve = Cubic(0.2, 0.0, 0.0, 1.0);

  /// Gentle crossfade between peer tabs or empty/settled states.
  static const Duration stateCrossfadeDuration = Duration(milliseconds: 180);
}

/// Material 3 theme configured with Leafwise Botanical tokens.
abstract final class LeafiaTheme {
  static ThemeData light() {
    const colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: LeafiaColors.forestGreen,
      onPrimary: LeafiaColors.onForestGreen,
      primaryContainer: LeafiaColors.sageTint,
      onPrimaryContainer: LeafiaColors.onSageTint,
      secondary: LeafiaColors.terracottaDeep,
      onSecondary: LeafiaColors.onTerracottaDeep,
      secondaryContainer: LeafiaColors.terracottaTint,
      onSecondaryContainer: LeafiaColors.onTerracottaTint,
      tertiary: LeafiaColors.waterBlueDeep,
      onTertiary: LeafiaColors.onWaterBlueDeep,
      tertiaryContainer: LeafiaColors.waterTint,
      onTertiaryContainer: LeafiaColors.onWaterTint,
      error: LeafiaColors.terracottaDeep,
      onError: LeafiaColors.onTerracottaDeep,
      surface: LeafiaColors.creamCanvas,
      onSurface: LeafiaColors.onCreamCanvas,
      surfaceContainerLowest: LeafiaColors.surfaceCard,
      surfaceContainerLow: LeafiaColors.surfaceSubtle,
      surfaceContainer: LeafiaColors.surfaceSubtle,
      surfaceContainerHigh: LeafiaColors.sageTint,
      surfaceContainerHighest: LeafiaColors.outlineSubtle,
      onSurfaceVariant: LeafiaColors.textMuted,
      outline: LeafiaColors.outlineSubtle,
      outlineVariant: LeafiaColors.sageBorder,
    );

    final textTheme = TextTheme(
      displayLarge: LeafiaTypography.headlineLg.copyWith(
        color: LeafiaColors.onCreamCanvas,
      ),
      headlineLarge: LeafiaTypography.headlineLgMobile.copyWith(
        color: LeafiaColors.onCreamCanvas,
      ),
      headlineMedium: LeafiaTypography.headlineMd.copyWith(
        color: LeafiaColors.onCreamCanvas,
      ),
      titleMedium: LeafiaTypography.titleMd.copyWith(
        color: LeafiaColors.onSurfaceCard,
      ),
      bodyMedium: LeafiaTypography.bodyMd.copyWith(
        color: LeafiaColors.onSurfaceCard,
      ),
      bodySmall: LeafiaTypography.bodySm.copyWith(
        color: LeafiaColors.textMuted,
      ),
      labelLarge: LeafiaTypography.labelLg.copyWith(
        color: LeafiaColors.onSurfaceCard,
      ),
      labelSmall: LeafiaTypography.labelSm.copyWith(
        color: LeafiaColors.textMuted,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: LeafiaTypography.fontFamily,
      colorScheme: colorScheme,
      extensions: <ThemeExtension<dynamic>>[LeafiaPalette.light()],
      scaffoldBackgroundColor: LeafiaColors.creamCanvas,
      textTheme: textTheme,
      dividerColor: LeafiaColors.outlineSubtle,
      appBarTheme: const AppBarTheme(
        backgroundColor: LeafiaColors.creamCanvas,
        foregroundColor: LeafiaColors.onCreamCanvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        color: LeafiaColors.surfaceCard,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: LeafiaRadii.borderXl),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: LeafiaColors.surfaceCard,
        hintStyle: LeafiaTypography.bodyMd.copyWith(
          color: LeafiaColors.textMuted,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: LeafiaSpacing.gutterLg,
          vertical: LeafiaSpacing.gutterMd,
        ),
        border: OutlineInputBorder(
          borderRadius: LeafiaRadii.borderMd,
          borderSide: const BorderSide(color: LeafiaColors.outlineSubtle),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: LeafiaRadii.borderMd,
          borderSide: const BorderSide(color: LeafiaColors.outlineSubtle),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: LeafiaRadii.borderMd,
          borderSide: const BorderSide(
            color: LeafiaColors.forestGreen,
            width: 1.5,
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: LeafiaColors.onCreamCanvas,
        contentTextStyle: LeafiaTypography.bodyMd.copyWith(
          color: LeafiaColors.surfaceCard,
        ),
        actionTextColor: LeafiaColors.sageTint,
        behavior: SnackBarBehavior.floating,
        insetPadding: const EdgeInsets.fromLTRB(
          LeafiaSpacing.pageMargin,
          LeafiaSpacing.gutterSm,
          LeafiaSpacing.pageMargin,
          LeafiaSpacing.gutterMd,
        ),
        shape: RoundedRectangleBorder(borderRadius: LeafiaRadii.borderMd),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: LeafiaColors.creamCanvas,
        surfaceTintColor: Colors.transparent,
        constraints: const BoxConstraints(maxWidth: 600),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(LeafiaRadii.xl),
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: LeafiaColors.surfaceCard,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: LeafiaTypography.headlineMd.copyWith(
          color: LeafiaColors.onCreamCanvas,
        ),
        contentTextStyle: LeafiaTypography.bodyMd.copyWith(
          color: LeafiaColors.textMuted,
        ),
        shape: RoundedRectangleBorder(borderRadius: LeafiaRadii.borderXl),
      ),
    );
  }

  /// Dark Botanical Material 3 theme using `LeafiaDarkColors`.
  static ThemeData dark() {
    const colorScheme = ColorScheme(
      brightness: Brightness.dark,
      primary: LeafiaDarkColors.forestGreen,
      onPrimary: LeafiaDarkColors.onForestGreen,
      primaryContainer: LeafiaDarkColors.sageTint,
      onPrimaryContainer: LeafiaDarkColors.onSageTint,
      secondary: LeafiaDarkColors.terracottaClay,
      onSecondary: LeafiaDarkColors.onTerracottaClay,
      secondaryContainer: LeafiaDarkColors.terracottaTint,
      onSecondaryContainer: LeafiaDarkColors.onTerracottaTint,
      tertiary: LeafiaDarkColors.waterBlue,
      onTertiary: LeafiaDarkColors.onWaterBlue,
      tertiaryContainer: LeafiaDarkColors.waterTint,
      onTertiaryContainer: LeafiaDarkColors.onWaterTint,
      error: LeafiaDarkColors.terracottaClay,
      onError: LeafiaDarkColors.onTerracottaClay,
      errorContainer: LeafiaDarkColors.terracottaTint,
      onErrorContainer: LeafiaDarkColors.onTerracottaTint,
      surface: LeafiaDarkColors.canvas,
      onSurface: LeafiaDarkColors.onCanvas,
      surfaceContainerLowest: LeafiaDarkColors.canvas,
      surfaceContainerLow: LeafiaDarkColors.surfaceCard,
      surfaceContainer: LeafiaDarkColors.surfaceCard,
      surfaceContainerHigh: LeafiaDarkColors.surfaceSubtle,
      surfaceContainerHighest: LeafiaDarkColors.outlineSubtle,
      onSurfaceVariant: LeafiaDarkColors.textMuted,
      outline: LeafiaDarkColors.outlineSubtle,
      outlineVariant: LeafiaDarkColors.sageBorder,
    );

    // Perceptual compensation for light text on dark botanical surfaces:
    // slightly opened tracking and leading to counteract halation.
    final textTheme = TextTheme(
      displayLarge: LeafiaTypography.headlineLg.copyWith(
        color: LeafiaDarkColors.onCanvas,
        letterSpacing: -0.35,
      ),
      headlineLarge: LeafiaTypography.headlineLgMobile.copyWith(
        color: LeafiaDarkColors.onCanvas,
        letterSpacing: -0.25,
      ),
      headlineMedium: LeafiaTypography.headlineMd.copyWith(
        color: LeafiaDarkColors.onCanvas,
        letterSpacing: -0.1,
      ),
      titleMedium: LeafiaTypography.titleMd.copyWith(
        color: LeafiaDarkColors.onSurfaceCard,
        letterSpacing: 0.0,
      ),
      bodyMedium: LeafiaTypography.bodyMd.copyWith(
        color: LeafiaDarkColors.onSurfaceCard,
        height: 21 / 14,
        letterSpacing: 0.15,
      ),
      bodySmall: LeafiaTypography.bodySm.copyWith(
        color: LeafiaDarkColors.textMuted,
        height: 17 / 12,
        letterSpacing: 0.15,
      ),
      labelLarge: LeafiaTypography.labelLg.copyWith(
        color: LeafiaDarkColors.onSurfaceCard,
        letterSpacing: 0.2,
      ),
      labelSmall: LeafiaTypography.labelSm.copyWith(
        color: LeafiaDarkColors.textMuted,
        letterSpacing: 0.2,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: LeafiaTypography.fontFamily,
      colorScheme: colorScheme,
      extensions: <ThemeExtension<dynamic>>[LeafiaPalette.dark()],
      scaffoldBackgroundColor: LeafiaDarkColors.canvas,
      textTheme: textTheme,
      dividerColor: LeafiaDarkColors.outlineSubtle,
      appBarTheme: const AppBarTheme(
        backgroundColor: LeafiaDarkColors.canvas,
        foregroundColor: LeafiaDarkColors.onCanvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        color: LeafiaDarkColors.surfaceCard,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: LeafiaRadii.borderXl,
          side: const BorderSide(color: LeafiaDarkColors.outlineSubtle),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: LeafiaDarkColors.surfaceSubtle,
        hintStyle: LeafiaTypography.bodyMd.copyWith(
          color: LeafiaDarkColors.textMuted,
        ),
        labelStyle: LeafiaTypography.bodyMd.copyWith(
          color: LeafiaDarkColors.textMuted,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: LeafiaSpacing.gutterLg,
          vertical: LeafiaSpacing.gutterMd,
        ),
        border: OutlineInputBorder(
          borderRadius: LeafiaRadii.borderMd,
          borderSide: const BorderSide(color: LeafiaDarkColors.outlineSubtle),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: LeafiaRadii.borderMd,
          borderSide: const BorderSide(color: LeafiaDarkColors.outlineSubtle),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: LeafiaRadii.borderMd,
          borderSide: const BorderSide(
            color: LeafiaDarkColors.forestGreen,
            width: 1.5,
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: LeafiaDarkColors.surfaceSubtle,
        contentTextStyle: LeafiaTypography.bodyMd.copyWith(
          color: LeafiaDarkColors.onCanvas,
        ),
        actionTextColor: LeafiaDarkColors.forestGreen,
        behavior: SnackBarBehavior.floating,
        insetPadding: const EdgeInsets.fromLTRB(
          LeafiaSpacing.pageMargin,
          LeafiaSpacing.gutterSm,
          LeafiaSpacing.pageMargin,
          LeafiaSpacing.gutterMd,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: LeafiaRadii.borderMd,
          side: const BorderSide(color: LeafiaDarkColors.outlineSubtle),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: LeafiaDarkColors.surfaceCard,
        surfaceTintColor: Colors.transparent,
        constraints: const BoxConstraints(maxWidth: 600),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(LeafiaRadii.xl),
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: LeafiaDarkColors.surfaceCard,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: LeafiaTypography.headlineMd.copyWith(
          color: LeafiaDarkColors.onCanvas,
        ),
        contentTextStyle: LeafiaTypography.bodyMd.copyWith(
          color: LeafiaDarkColors.textMuted,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: LeafiaRadii.borderXl,
          side: const BorderSide(color: LeafiaDarkColors.outlineSubtle),
        ),
      ),
    );
  }
}
