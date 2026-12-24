import 'package:material_ui/material_ui.dart';
import 'package:mornye/theme/app_theme.dart';
import 'package:mornye/theme/app_tokens.dart';

/// AMOLED dark frosted-glass visual theme inspired by the Mochy blueprint.
///
/// Scoped to the app shell (floating mini-player and navigation capsule) and
/// the Home screen; all other screens inherit clean AMOLED dark Material
/// defaults with pure black surfaces and high-contrast typography.
@immutable
class MochyTheme extends ThemeExtension<MochyTheme> {
  const MochyTheme();

  static const Color scaffoldBackground = Colors.black;
  static const Color surfaceLow = Color(0xFF0E0E10);
  static const Color surface = Color(0xFF141416);
  static const Color surfaceHigh = Color(0xFF1C1C1F);
  static const Color surfaceHighest = Color(0xFF26262A);

  static const Color primaryText = Colors.white;
  static const Color secondaryText = Color(0xFF9A9AA0);

  static const Color glassFill = Color(0xB8141416);
  static const Color glassFillOpaque = Color(0xFF18181B);
  static const Color glassBorder = Color(0x1FFFFFFF);
  static const Color glassActivePill = Color(0x28FFFFFF);
  static const Color menuButtonFill = Color(0x1AFFFFFF);
  static const Color codecBadgeBorder = Color(0x4DFFFFFF);

  static const double blurSigma = 28;
  static const double barMargin = 14;
  static const double barGap = 8;
  static const double bottomMargin = 8;
  static const double miniPlayerRadius = 24;
  static const double miniPlayerHeight = 68;
  static const double bottomNavHeight = 64;

  static ThemeData build({
    bool useSystemFont = false,
    String? fontFamily,
  }) {
    const scheme = ColorScheme(
      brightness: Brightness.dark,
      primary: Colors.white,
      onPrimary: Colors.black,
      primaryContainer: Color(0xFF26262A),
      onPrimaryContainer: Colors.white,
      secondary: Color(0xFFD4D4D8),
      onSecondary: Colors.black,
      secondaryContainer: Color(0xFF222226),
      onSecondaryContainer: Colors.white,
      tertiary: Colors.white,
      onTertiary: Colors.black,
      tertiaryContainer: Color(0xFF26262A),
      onTertiaryContainer: Colors.white,
      error: Color(0xFFFF453A),
      onError: Colors.white,
      errorContainer: Color(0xFF3A1210),
      onErrorContainer: Color(0xFFFFB4AB),
      surface: scaffoldBackground,
      onSurface: primaryText,
      onSurfaceVariant: secondaryText,
      surfaceDim: scaffoldBackground,
      surfaceBright: surfaceHigh,
      surfaceContainerLowest: scaffoldBackground,
      surfaceContainerLow: surfaceLow,
      surfaceContainer: surface,
      surfaceContainerHigh: surfaceHigh,
      surfaceContainerHighest: surfaceHighest,
      outline: Color(0x3DFFFFFF),
      outlineVariant: Color(0x1FFFFFFF),
      shadow: Colors.black,
      scrim: Colors.black,
      inverseSurface: Colors.white,
      onInverseSurface: Colors.black,
      inversePrimary: Colors.black,
    );

    final base = AppTheme.dark(
      dynamicScheme: scheme,
      isAmoled: true,
      useSystemFont: useSystemFont,
      fontFamily: fontFamily,
    );
    return base.copyWith(
      scaffoldBackgroundColor: scaffoldBackground,
      canvasColor: scaffoldBackground,
      extensions: [
        for (final extension in base.extensions.values)
          if (extension is! MochyTheme) extension,
        const MochyTheme(),
      ],
    );
  }

  /// Convenience accessor for Mochy tokens, keeping Material's [AppTokens].
  static AppTokens tokensOf(BuildContext context) => context.tokens;

  @override
  MochyTheme copyWith() => const MochyTheme();

  @override
  MochyTheme lerp(ThemeExtension<MochyTheme>? other, double t) =>
      t < 0.5 ? this : (other is MochyTheme ? other : this);
}

extension MochyThemeContext on BuildContext {
  bool get isMochy => Theme.of(this).extension<MochyTheme>() != null;
}
