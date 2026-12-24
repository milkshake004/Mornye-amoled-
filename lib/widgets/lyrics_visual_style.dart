import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

/// Maps a persisted lyrics weight integer (`400..800`) to [FontWeight].
FontWeight lyricsFontWeightFromInt(int weight) => FontWeight.values.firstWhere(
  (candidate) => candidate.value == weight,
  orElse: () => FontWeight.w700,
);

/// Returns a weight 1 step lighter for romanization and 2 steps lighter for
/// translation relative to [primary], matching the UI description.
FontWeight lyricsSupplementFontWeight(
  FontWeight primary, {
  required bool translation,
}) {
  final target = (primary.value - (translation ? 200 : 100)).clamp(300, 700);
  return FontWeight.values.firstWhere(
    (candidate) => candidate.value == target,
    orElse: () => FontWeight.w500,
  );
}

/// Replaces or appends the `wght` OpenType variation axis while preserving
/// other axes such as `ROND` on bundled variable fonts (`Google Sans Flex`).
List<FontVariation> lyricsFontVariations(
  List<FontVariation>? existing,
  FontWeight weight,
) {
  final variations = <FontVariation>[
    if (existing != null)
      for (final variation in existing)
        if (variation.axis != 'wght') variation,
    FontVariation('wght', weight.value.toDouble()),
  ];
  return variations;
}

/// Removes any `wght` variation axis so static Google Font faces use their
/// loaded variant without interference.
List<FontVariation>? _withoutWeightVariation(List<FontVariation>? existing) {
  if (existing == null) return null;
  final filtered = [
    for (final variation in existing)
      if (variation.axis != 'wght') variation,
  ];
  return filtered.isEmpty ? null : filtered;
}

/// Applies the selected lyrics font family and [fontWeight] to [base].
///
/// Passes [fontWeight] directly into [GoogleFonts.getFont] so each Google Font
/// loads the requested weight variant instead of staying stuck on Regular, and
/// sets the `wght` [FontVariation] for bundled/system/custom variable fonts
/// (`InterVariable.ttf`, `GoogleSansFlex.ttf`, or variable `.ttf`/`.otf`).
TextStyle applyLyricsFont(
  TextStyle base, {
  required String? fontFamily,
  required bool googleFont,
  required FontWeight fontWeight,
}) {
  if (googleFont && fontFamily != null) {
    final cleaned = base.copyWith(
      fontWeight: fontWeight,
      fontVariations: _withoutWeightVariation(base.fontVariations),
    );
    return GoogleFonts.getFont(
      fontFamily,
      textStyle: cleaned,
      fontWeight: fontWeight,
    );
  }
  return base.copyWith(
    fontFamily: fontFamily,
    fontWeight: fontWeight,
    fontVariations: lyricsFontVariations(base.fontVariations, fontWeight),
  );
}

/// Multi-layer glow configuration for the selected `lyricsGlowLevel`.
class LyricsGlowSpec {
  const LyricsGlowSpec({
    required this.intensity,
    required this.layers,
  });

  final double intensity;

  /// Blur layers ordered tight-to-wide. `sigma` is a Gaussian blur sigma;
  /// `Shadow.blurRadius` uses `sigma * 2`.
  final List<({double sigma, double alpha})> layers;

  bool get enabled => intensity > 0 && layers.isNotEmpty;

  double get maxSigma => layers.isEmpty
      ? 0
      : layers.fold<double>(0, (max, layer) => math.max(max, layer.sigma));

  static const LyricsGlowSpec off = LyricsGlowSpec(
    intensity: 0,
    layers: [],
  );

  static const LyricsGlowSpec subtle = LyricsGlowSpec(
    intensity: 0.25,
    layers: [
      (sigma: 3.5, alpha: 0.34),
      (sigma: 9.0, alpha: 0.18),
    ],
  );

  static const LyricsGlowSpec medium = LyricsGlowSpec(
    intensity: 0.50,
    layers: [
      (sigma: 5.5, alpha: 0.58),
      (sigma: 14.0, alpha: 0.32),
    ],
  );

  static const LyricsGlowSpec strong = LyricsGlowSpec(
    intensity: 0.85,
    layers: [
      (sigma: 7.5, alpha: 0.82),
      (sigma: 19.0, alpha: 0.48),
      (sigma: 30.0, alpha: 0.24),
    ],
  );

  static LyricsGlowSpec of(String level) => switch (level) {
    'subtle' => subtle,
    'medium' => medium,
    'strong' => strong,
    _ => off,
  };

  /// Multi-layer soft bloom [Shadow] list for text painted outside a
  /// `ShaderMask`. Returns `null` when glow is turned off.
  List<Shadow>? shadowsFor(Color color, {double strength = 1.0}) {
    if (!enabled || strength <= 0) return null;
    final clamped = strength.clamp(0.0, 1.0);
    return [
      for (final layer in layers)
        Shadow(
          color: color.withValues(alpha: (layer.alpha * clamped).clamp(0.0, 1.0)),
          blurRadius: layer.sigma * 2.0,
        ),
    ];
  }
}

/// Ensures an artwork-extracted color stays vibrant and readable as a luminous
/// glow over dark/AMOLED lyric surfaces while preserving its hue.
Color boostLyricsGlowAccent(Color color) {
  final hsl = HSLColor.fromColor(color);
  if (hsl.saturation < 0.08) {
    return hsl.withLightness(math.max(hsl.lightness, 0.90)).toColor();
  }
  final targetLightness = hsl.lightness < 0.58
      ? 0.64
      : hsl.lightness > 0.82
      ? 0.78
      : hsl.lightness;
  final targetSaturation = hsl.saturation < 0.55
      ? math.min(0.75, hsl.saturation + 0.18)
      : hsl.saturation;
  return hsl
      .withLightness(targetLightness)
      .withSaturation(targetSaturation)
      .toColor();
}

/// Resolves the active lyric glow color without ever falling back to
/// `Theme.of(context).colorScheme.primary`.
///
/// - `'white'` always resolves to pure [Colors.white].
/// - `'accent'` resolves to the boosted track artwork palette color, or
///   [Colors.white] only when no artwork color is loaded.
Color resolveLyricsGlowColor({
  required String mode,
  Color? artworkAccentColor,
}) {
  if (mode == 'accent' && artworkAccentColor != null) {
    return boostLyricsGlowAccent(artworkAccentColor);
  }
  return Colors.white;
}

/// Smooth rise-hold-settle envelope in `0..1` with zero velocity jump at both
/// ends of a word's timing window.
double lyricsWordWave(double progress) {
  final t = progress.clamp(0.0, 1.0);
  if (t <= 0 || t >= 1) return 0;
  if (t < 0.35) {
    return Curves.easeOutCubic.transform(t / 0.35);
  }
  if (t <= 0.65) {
    return 1.0;
  }
  return Curves.easeInOutCubic.transform((1.0 - t) / 0.35);
}

/// Gentle Apple Music–style spring scale over a word's timing window:
/// starts at `1.0`, softly overshoots to `~1.068`, and settles cleanly to `1.0`.
double lyricsSpringPopScale(double progress) {
  final t = progress.clamp(0.0, 1.0);
  if (t <= 0 || t >= 1) return 1.0;
  return 1.0 +
      0.14 *
          math.sin(t * math.pi * 2.5) *
          math.exp(-t * 4.2) *
          (1.0 - t * t);
}

/// Subtle breathing scale for `soft_bloom`: `1.0 -> 1.028 -> 1.0`.
double lyricsSoftBloomScale(double progress) =>
    1.0 + 0.028 * lyricsWordWave(progress);

/// Crisp settle scale for `focus_sharpen`: `0.984 -> 1.0`.
double lyricsFocusSharpenScale(double progress) {
  final t = progress.clamp(0.0, 1.0);
  return 0.984 + 0.016 * Curves.easeOutCubic.transform(t);
}

/// Blur sigma for `focus_sharpen`: softly defocused pending word pulls into
/// razor-sharp focus (`1.8 -> 0.0`) as it is sung.
double lyricsFocusSharpenSigma(double progress) {
  final t = progress.clamp(0.0, 1.0);
  if (t >= 0.78) return 0.0;
  return 1.8 * (1.0 - Curves.easeOutCubic.transform(t / 0.78));
}
