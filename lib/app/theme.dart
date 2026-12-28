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

/// Typography tokens anchored to `Plus Jakarta Sans`.
abstract final class LeafiaTypography {
  static const String fontFamily = 'Plus Jakarta Sans';

  static const TextStyle headlineLg = TextStyle(
    fontFamily: fontFamily,
    fontSize: 34,
    fontWeight: FontWeight.w800,
    height: 40 / 34,
    letterSpacing: -0.5,
    color: LeafiaColors.onCreamCanvas,
  );

  static const TextStyle headlineLgMobile = TextStyle(
    fontFamily: fontFamily,
    fontSize: 26,
    fontWeight: FontWeight.w800,
    height: 32 / 26,
    letterSpacing: -0.4,
    color: LeafiaColors.onCreamCanvas,
  );

  static const TextStyle headlineMd = TextStyle(
    fontFamily: fontFamily,
    fontSize: 20,
    fontWeight: FontWeight.w700,
    height: 26 / 20,
    letterSpacing: -0.2,
    color: LeafiaColors.onCreamCanvas,
  );

  static const TextStyle titleMd = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w700,
    height: 22 / 16,
    letterSpacing: -0.1,
    color: LeafiaColors.onSurfaceCard,
  );

  static const TextStyle bodyMd = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    height: 20 / 14,
    letterSpacing: 0,
    color: LeafiaColors.onSurfaceCard,
  );

  static const TextStyle bodySm = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    height: 16 / 12,
    letterSpacing: 0,
    color: LeafiaColors.textMuted,
  );

  static const TextStyle labelLg = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w700,
    height: 18 / 14,
    letterSpacing: 0.1,
    color: LeafiaColors.onSurfaceCard,
  );

  static const TextStyle labelSm = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w600,
    height: 16 / 12,
    letterSpacing: 0.1,
    color: LeafiaColors.textMuted,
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
      displayLarge: LeafiaTypography.headlineLg,
      headlineLarge: LeafiaTypography.headlineLgMobile,
      headlineMedium: LeafiaTypography.headlineMd,
      titleMedium: LeafiaTypography.titleMd,
      bodyMedium: LeafiaTypography.bodyMd,
      bodySmall: LeafiaTypography.bodySm,
      labelLarge: LeafiaTypography.labelLg,
      labelSmall: LeafiaTypography.labelSm,
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: LeafiaTypography.fontFamily,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: LeafiaColors.creamCanvas,
      textTheme: textTheme,
      dividerColor: LeafiaColors.outlineSubtle,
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
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: LeafiaRadii.borderMd),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: LeafiaColors.creamCanvas,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(LeafiaRadii.xl),
          ),
        ),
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

    final textTheme = TextTheme(
      displayLarge: LeafiaTypography.headlineLg.copyWith(
        color: LeafiaDarkColors.onCanvas,
      ),
      headlineLarge: LeafiaTypography.headlineLgMobile.copyWith(
        color: LeafiaDarkColors.onCanvas,
      ),
      headlineMedium: LeafiaTypography.headlineMd.copyWith(
        color: LeafiaDarkColors.onCanvas,
      ),
      titleMedium: LeafiaTypography.titleMd.copyWith(
        color: LeafiaDarkColors.onSurfaceCard,
      ),
      bodyMedium: LeafiaTypography.bodyMd.copyWith(
        color: LeafiaDarkColors.onSurfaceCard,
      ),
      bodySmall: LeafiaTypography.bodySm.copyWith(
        color: LeafiaDarkColors.textMuted,
      ),
      labelLarge: LeafiaTypography.labelLg.copyWith(
        color: LeafiaDarkColors.onSurfaceCard,
      ),
      labelSmall: LeafiaTypography.labelSm.copyWith(
        color: LeafiaDarkColors.textMuted,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: LeafiaTypography.fontFamily,
      colorScheme: colorScheme,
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
        shape: RoundedRectangleBorder(
          borderRadius: LeafiaRadii.borderMd,
          side: const BorderSide(color: LeafiaDarkColors.outlineSubtle),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: LeafiaDarkColors.surfaceCard,
        surfaceTintColor: Colors.transparent,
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
