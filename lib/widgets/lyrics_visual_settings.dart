import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mornye/providers/custom_font_provider.dart';
import 'package:mornye/providers/music_player_provider.dart';
import 'package:mornye/providers/settings_provider.dart';
import 'package:mornye/services/custom_font_service.dart';
import 'package:mornye/theme/cover_palette.dart';
import 'package:mornye/widgets/app_bottom_sheet.dart';
import 'package:mornye/widgets/app_snack_bar.dart';
import 'package:mornye/widgets/lyrics_visual_style.dart';
import 'package:mornye/widgets/settings_choice_item.dart';
import 'package:mornye/widgets/settings_group.dart';
import 'dart:ui' show ImageFilter;

final lyricsPreviewAnimationProvider = Provider<bool>((ref) => true);

class LyricsVisualSettings extends ConsumerStatefulWidget {
  const LyricsVisualSettings({super.key});

  @override
  ConsumerState<LyricsVisualSettings> createState() =>
      _LyricsVisualSettingsState();
}

class _LyricsVisualSettingsState extends ConsumerState<LyricsVisualSettings>
    with SingleTickerProviderStateMixin {
  late final AnimationController _preview = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3360),
  );
  bool _importing = false;

  @override
  void initState() {
    super.initState();
    if (ref.read(lyricsPreviewAnimationProvider)) _preview.repeat();
  }

  @override
  void dispose() {
    _preview.dispose();
    super.dispose();
  }

  Future<void> _importFont() async {
    setState(() => _importing = true);
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['ttf', 'otf'],
      );
      if (file == null || !mounted) return;
      if ((await file.length() ?? 0) > CustomFontService.maxBytes) {
        throw const FormatException('Font exceeds import limit');
      }
      final id = await CustomFontService.instance.import(
        await file.readAsBytes(),
      );
      if (mounted) {
        ref.read(settingsProvider.notifier).setLyricsCustomFont(id, file.name);
      }
    } on Exception catch (error) {
      if (mounted) {
        showAppSnackBar(
          context,
          content: Text('Could not import that font file: $error'),
        );
      }
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    final colors = Theme.of(context).colorScheme;
    final customFont = settings.lyricsFontFamily == 'custom'
        ? ref.watch(lyricsCustomFontFamilyProvider).asData?.value
        : null;
    final family = switch (settings.lyricsFontFamily) {
      'system' => null,
      'custom' => customFont,
      final name => name,
    };
    final isGoogleFont =
        settings.lyricsFontFamily != 'system' &&
        settings.lyricsFontFamily != 'custom' &&
        settings.lyricsFontFamily != 'Inter';
    final weight = lyricsFontWeightFromInt(settings.lyricsFontWeight);
    final supportWeight = lyricsSupplementFontWeight(
      weight,
      translation: true,
    );
    final inherited = DefaultTextStyle.of(
      context,
    ).style.merge(Theme.of(context).textTheme.bodyMedium);
    final primary = applyLyricsFont(
      inherited.copyWith(
        color: colors.onSurface,
        fontSize: 20,
        height: 1.25,
      ),
      fontFamily: family,
      googleFont: isGoogleFont,
      fontWeight: weight,
    );
    final secondary = applyLyricsFont(
      inherited.copyWith(
        color: colors.onSurfaceVariant,
        fontSize: 20 * 0.66,
        height: 1.3,
      ),
      fontFamily: family,
      googleFont: isGoogleFont,
      fontWeight: supportWeight,
    );
    final glowSpec = LyricsGlowSpec.of(settings.lyricsGlowLevel);
    final artUri = settings.lyricsGlowColor == 'accent'
        ? ref.watch(
            currentMediaItemProvider.select(
              (item) => item.value?.artUri?.toString(),
            ),
          )
        : null;

    return CoverSourceColorBuilder(
      imageSource: artUri,
      builder: (context, sourceColor) {
        final glowColor = resolveLyricsGlowColor(
          mode: settings.lyricsGlowColor,
          artworkAccentColor: sourceColor,
        );
        final isLight = Theme.of(context).brightness == Brightness.light;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _PreviewCard(
              animation: _preview,
              style: settings.lyricsLayoutStyle,
              animationStyle: settings.lyricsWordAnimationStyle,
              textStyle: primary,
              secondaryStyle: secondary,
              glowSpec: glowSpec,
              glowColor: glowColor,
              glowColorMode: settings.lyricsGlowColor,
            ),
            SettingsChoiceItem<String>(
              icon: Icons.view_agenda_outlined,
              title: 'Lyrics layout',
              description: 'Choose how synced lyrics are arranged.',
              selected: settings.lyricsLayoutStyle,
              choices: const [
                AppChoice('default', Icons.lyrics_outlined, 'Default'),
                AppChoice('apple', Icons.format_align_left, 'Apple Style'),
                AppChoice('centered', Icons.format_align_center, 'Centered'),
                AppChoice('minimal', Icons.contrast, 'Minimal'),
              ],
              onSelected: notifier.setLyricsLayoutStyle,
            ),
            SettingsChoiceItem<String>(
              icon: Icons.auto_awesome_outlined,
              title: 'Word animation',
              description:
                  'Applies to timed words; line-synced lyrics remain smooth.',
              selected: settings.lyricsWordAnimationStyle,
              choices: const [
                AppChoice('default', Icons.lyrics_outlined, 'Default'),
                AppChoice('fluid_sweep', Icons.waves, 'Fluid Sweep'),
                AppChoice('spring_pop', Icons.bolt, 'Spring Pop'),
                AppChoice('float_lift', Icons.north, 'Float & Lift'),
                AppChoice('soft_bloom', Icons.blur_on, 'Soft Bloom'),
                AppChoice(
                  'focus_sharpen',
                  Icons.center_focus_strong,
                  'Focus Sharpen',
                ),
              ],
              onSelected: notifier.setLyricsWordAnimationStyle,
            ),
            SettingsChoiceItem<int>(
              icon: Icons.format_bold,
              title: 'Lyrics font weight',
              description: 'Translation and romanization use lighter weights.',
              selected: settings.lyricsFontWeight,
              choices: const [
                AppChoice(400, Icons.text_fields, 'Regular'),
                AppChoice(500, Icons.text_fields, 'Medium'),
                AppChoice(600, Icons.text_fields, 'SemiBold'),
                AppChoice(700, Icons.format_bold, 'Bold'),
                AppChoice(800, Icons.format_bold, 'ExtraBold'),
              ],
              onSelected: notifier.setLyricsFontWeight,
            ),
            SettingsChoiceItem<String>(
              icon: Icons.text_fields,
              title: 'Lyrics font family',
              description: 'Custom font files are saved on this device.',
              selected: settings.lyricsFontFamily,
              subtitle: settings.lyricsFontFamily == 'custom'
                  ? (settings.lyricsCustomFontName.isEmpty
                        ? 'System Default'
                        : settings.lyricsCustomFontName)
                  : settings.lyricsFontFamily == 'system'
                  ? 'System Default'
                  : settings.lyricsFontFamily,
              choices: const [
                AppChoice('system', Icons.phone_android, 'System Default'),
                AppChoice('Inter', Icons.text_fields, 'Inter'),
                AppChoice('Outfit', Icons.text_fields, 'Outfit'),
                AppChoice(
                  'Plus Jakarta Sans',
                  Icons.text_fields,
                  'Plus Jakarta Sans',
                ),
                AppChoice(
                  'Playfair Display',
                  Icons.text_fields,
                  'Playfair Display',
                ),
                AppChoice('Space Grotesk', Icons.text_fields, 'Space Grotesk'),
                AppChoice('JetBrains Mono', Icons.code, 'JetBrains Mono'),
                AppChoice('custom', Icons.upload_file, 'Imported Font'),
              ],
              onSelected: notifier.setLyricsFontFamily,
            ),
            SettingsItem(
              icon: Icons.upload_file,
              title: 'Import lyrics font',
              subtitle: settings.lyricsCustomFontName.isEmpty
                  ? 'Choose a local .ttf or .otf file'
                  : settings.lyricsCustomFontName,
              trailing: settings.lyricsCustomFontId.isEmpty || _importing
                  ? null
                  : IconButton(
                      tooltip: 'Remove imported font',
                      onPressed: () => notifier.setLyricsCustomFont('', ''),
                      icon: const Icon(Icons.close),
                    ),
              onTap: _importing ? null : _importFont,
            ),
            SettingsChoiceItem<String>(
              icon: Icons.light_mode_outlined,
              title: 'Active lyric glow',
              selected: settings.lyricsGlowLevel,
              choices: const [
                AppChoice('off', Icons.remove, 'Off'),
                AppChoice('subtle', Icons.blur_on, 'Subtle'),
                AppChoice('medium', Icons.blur_on, 'Medium'),
                AppChoice('strong', Icons.blur_on, 'Strong'),
              ],
              onSelected: notifier.setLyricsGlowLevel,
            ),
            SettingsChoiceItem<String>(
              icon: Icons.palette_outlined,
              title: 'Glow color',
              selected: settings.lyricsGlowColor,
              choices: [
                AppChoice(
                  'white',
                  Icons.circle,
                  'White',
                  iconColor: Colors.white,
                  leading: SizedBox(
                    width: 24,
                    height: 24,
                    child: Center(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: colors.outlineVariant.withValues(
                              alpha: isLight ? 0.85 : 0.25,
                            ),
                          ),
                        ),
                        child: const SizedBox(width: 18, height: 18),
                      ),
                    ),
                  ),
                ),
                AppChoice(
                  'accent',
                  Icons.color_lens_outlined,
                  'Album Art Accent',
                  iconColor: sourceColor == null
                      ? Colors.white
                      : boostLyricsGlowAccent(sourceColor),
                ),
              ],
              onSelected: notifier.setLyricsGlowColor,
              enabled: settings.lyricsGlowLevel != 'off',
              showDivider: false,
            ),
          ],
        );
      },
    );
  }
}

class _PreviewCard extends StatelessWidget {
  const _PreviewCard({
    required this.animation,
    required this.style,
    required this.animationStyle,
    required this.textStyle,
    required this.secondaryStyle,
    required this.glowSpec,
    required this.glowColor,
    required this.glowColorMode,
  });

  final Animation<double> animation;
  final String style;
  final String animationStyle;
  final TextStyle textStyle;
  final TextStyle secondaryStyle;
  final LyricsGlowSpec glowSpec;
  final Color glowColor;
  final String glowColorMode;

  static const _words = ['I', 'found', 'a', 'place', 'in', 'the', 'sun'];
  static const _totalMs = 3360.0;
  static const _wordMs = 480.0;
  static const _glowTailMs = 450.0;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final alignment = switch (style) {
      'apple' => Alignment.centerLeft,
      'centered' || 'minimal' => Alignment.center,
      _ => Alignment.centerLeft,
    };
    final wrapAlignment = switch (style) {
      'apple' => WrapAlignment.start,
      'centered' || 'minimal' => WrapAlignment.center,
      _ => WrapAlignment.start,
    };
    final textAlign = switch (style) {
      'apple' => TextAlign.left,
      'centered' || 'minimal' => TextAlign.center,
      _ => TextAlign.left,
    };
    final activeInk = glowColorMode == 'accent'
        ? glowColor
        : (isDark ? Colors.white : colors.onSurface);
    final pendingInk = animationStyle == 'focus_sharpen'
        ? (isDark
              ? colors.onSurface.withValues(alpha: 0.24)
              : colors.onSurfaceVariant.withValues(alpha: 0.72))
        : style == 'minimal'
        ? (isDark
              ? colors.onSurfaceVariant.withValues(alpha: 0.42)
              : colors.onSurfaceVariant)
        : (isDark
              ? colors.onSurfaceVariant.withValues(alpha: 0.50)
              : colors.onSurfaceVariant);
    final wordSpacing = (textStyle.fontSize ?? 20) * 0.26;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: colors.outlineVariant.withValues(alpha: 0.6),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'LIVE PREVIEW',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: colors.onSurfaceVariant,
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: 8),
              AnimatedBuilder(
                animation: animation,
                builder: (context, _) {
                  final elapsed = animation.value * _totalMs;
                  return Align(
                    alignment: alignment,
                    child: Wrap(
                      alignment: wrapAlignment,
                      spacing: wordSpacing,
                      runSpacing: 2,
                      children: [
                        for (var index = 0; index < _words.length; index++)
                          _PreviewWord(
                            word: _words[index],
                            textStyle: textStyle,
                            style: style,
                            animationStyle: animationStyle,
                            progress: ((elapsed - index * _wordMs) / _wordMs)
                                .clamp(0.0, 1.0),
                            sinceEnd: elapsed - (index + 1) * _wordMs,
                            glowTailMs: _glowTailMs,
                            activeInk: activeInk,
                            pendingInk: pendingInk,
                            glowSpec: glowSpec,
                            glowColor: glowColor,
                          ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 5),
              Text(
                'I found my way back home',
                textAlign: textAlign,
                style: secondaryStyle,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PreviewWord extends StatelessWidget {
  const _PreviewWord({
    required this.word,
    required this.textStyle,
    required this.style,
    required this.animationStyle,
    required this.progress,
    required this.sinceEnd,
    required this.glowTailMs,
    required this.activeInk,
    required this.pendingInk,
    required this.glowSpec,
    required this.glowColor,
  });

  final String word;
  final TextStyle textStyle;
  final String style;
  final String animationStyle;
  final double progress;
  final double sinceEnd;
  final double glowTailMs;
  final Color activeInk;
  final Color pendingInk;
  final LyricsGlowSpec glowSpec;
  final Color glowColor;

  @override
  Widget build(BuildContext context) {
    final active = progress > 0 && progress < 1;
    final glowStrength = !glowSpec.enabled
        ? 0.0
        : progress > 0 && progress < 1
        ? Curves.easeOutCubic.transform((progress / 0.45).clamp(0.0, 1.0))
        : sinceEnd >= 0 && sinceEnd < glowTailMs
        ? 1.0 - Curves.easeInOutCubic.transform(sinceEnd / glowTailMs)
        : 0.0;
    final shadows = glowSpec.shadowsFor(glowColor, strength: glowStrength);
    final wave = lyricsWordWave(progress);

    final double lift = switch (animationStyle) {
      'fluid_sweep' => 1.8 * wave,
      'float_lift' => 3.0 * wave,
      'default' => 1.5 * wave,
      _ => 0.0,
    };
    final double scale = switch (animationStyle) {
      'spring_pop' => lyricsSpringPopScale(progress),
      'float_lift' => 1.0 + 0.03 * wave,
      'soft_bloom' => lyricsSoftBloomScale(progress),
      'focus_sharpen' => lyricsFocusSharpenScale(progress),
      _ => (style == 'apple' && active) ? 1.04 : 1.0,
    };

    final easedProgress = Curves.easeOutCubic.transform(progress);
    final usesSweepMask =
        (animationStyle == 'fluid_sweep' ||
            animationStyle == 'default' ||
            animationStyle == 'spring_pop' ||
            animationStyle == 'float_lift') &&
        active;

    Widget content;
    if (usesSweepMask) {
      final feather = animationStyle == 'fluid_sweep' ? 0.36 : 0.24;
      final head = (progress * (1 + feather)).clamp(0.0, 1.0 + feather);
      final leadStop = (head - feather).clamp(0.0, 1.0);
      final edgeStop = (head - feather * 0.35).clamp(leadStop, 1.0);
      final endStop = head.clamp(edgeStop, 1.0);
      final sheenColor = Color.lerp(activeInk, glowColor, 0.55) ?? activeInk;
      final baseWord = Text(
        word,
        style: textStyle.copyWith(color: Colors.white),
      );
      final masked = ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: (bounds) => LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [activeInk, sheenColor, pendingInk, pendingInk],
          stops: [leadStop, edgeStop, endStop, 1.0],
        ).createShader(bounds),
        child: baseWord,
      );
      // Paint multi-layer glow shadows strictly outside the ShaderMask so the
      // bloom is never clipped or tinted by the sweep gradient.
      content = shadows == null
          ? masked
          : Stack(
              clipBehavior: Clip.none,
              children: [
                Text(
                  word,
                  style: textStyle.copyWith(
                    color: glowColor.withValues(alpha: 0.01),
                    shadows: shadows,
                  ),
                ),
                masked,
              ],
            );
    } else {
      final settledColor = progress >= 1
          ? activeInk
          : progress <= 0
          ? pendingInk
          : Color.lerp(pendingInk, activeInk, easedProgress) ?? activeInk;
      content = Text(
        word,
        style: textStyle.copyWith(
          color: settledColor,
          shadows: shadows,
        ),
      );
    }

    if (animationStyle == 'focus_sharpen') {
      final sigma = progress >= 1
          ? 0.0
          : lyricsFocusSharpenSigma(progress);
      if (sigma > 0.02) {
        content = ImageFiltered(
          imageFilter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
          child: content,
        );
      }
    }

    if (lift != 0 || scale != 1.0) {
      content = Transform.translate(
        offset: Offset(0, -lift),
        child: Transform.scale(
          scale: scale,
          child: content,
        ),
      );
    }
    return content;
  }
}
