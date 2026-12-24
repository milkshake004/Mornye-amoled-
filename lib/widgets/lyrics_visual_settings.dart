import 'dart:math' as math;

import 'package:file_picker/file_picker.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mornye/models/settings.dart';
import 'package:mornye/providers/custom_font_provider.dart';
import 'package:mornye/providers/settings_provider.dart';
import 'package:mornye/services/custom_font_service.dart';
import 'package:mornye/widgets/app_bottom_sheet.dart';
import 'package:mornye/widgets/app_snack_bar.dart';
import 'package:mornye/widgets/settings_choice_item.dart';
import 'package:mornye/widgets/settings_group.dart';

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
    final customFont = ref.watch(lyricsCustomFontFamilyProvider).asData?.value;
    final family = switch (settings.lyricsFontFamily) {
      'system' => null,
      'custom' => customFont,
      final name => name,
    };
    final fontStyle = family == null
        ? const TextStyle()
        : settings.lyricsFontFamily == 'custom' || family == 'Inter'
        ? TextStyle(fontFamily: family)
        : GoogleFonts.getFont(family);
    final weight = FontWeight.values.firstWhere(
      (value) => value.value == settings.lyricsFontWeight,
      orElse: () => FontWeight.w700,
    );
    final intensity = _glowIntensity(settings.lyricsGlowLevel);
    final glowColor = settings.lyricsGlowColor == 'accent'
        ? colors.primary
        : colors.onSurface;
    final primary = fontStyle.copyWith(
      color: colors.onSurface,
      fontSize: 20,
      fontWeight: weight,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _PreviewCard(
          animation: _preview,
          style: settings.lyricsLayoutStyle,
          animationStyle: settings.lyricsWordAnimationStyle,
          textStyle: primary,
          glowColor: glowColor,
          glowIntensity: intensity,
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
            const AppChoice('white', Icons.circle, 'White'),
            AppChoice('accent', Icons.color_lens_outlined, 'Album Art Accent'),
          ],
          onSelected: notifier.setLyricsGlowColor,
          enabled: settings.lyricsGlowLevel != 'off',
          showDivider: false,
        ),
      ],
    );
  }
}

double _glowIntensity(String level) => switch (level) {
  'subtle' => 0.22,
  'medium' => 0.42,
  'strong' => 0.68,
  _ => 0,
};

class _PreviewCard extends StatelessWidget {
  const _PreviewCard({
    required this.animation,
    required this.style,
    required this.animationStyle,
    required this.textStyle,
    required this.glowColor,
    required this.glowIntensity,
  });

  final Animation<double> animation;
  final String style;
  final String animationStyle;
  final TextStyle textStyle;
  final Color glowColor;
  final double glowIntensity;

  static const _words = ['I ', 'found ', 'a ', 'place ', 'in ', 'the ', 'sun'];

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final alignment = switch (style) {
      'apple' => Alignment.centerLeft,
      'centered' || 'minimal' => Alignment.center,
      _ => Alignment.centerLeft,
    };
    final textAlign = switch (style) {
      'apple' => TextAlign.left,
      'centered' || 'minimal' => TextAlign.center,
      _ => TextAlign.left,
    };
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
            crossAxisAlignment: CrossAxisAlignment.start,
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
                  final elapsed = animation.value * 3360;
                  final spans = <TextSpan>[];
                  for (var index = 0; index < _words.length; index++) {
                    final start = index * 480.0;
                    final progress = ((elapsed - start) / 480).clamp(0.0, 1.0);
                    final active = elapsed >= start && elapsed < start + 480;
                    final focusDim =
                        animationStyle == 'focus_sharpen' && !active;
                    final color = (style == 'minimal' && !active) || focusDim
                        ? colors.onSurface.withValues(alpha: 0.55)
                        : progress > 0
                        ? Color.lerp(
                            colors.onSurfaceVariant,
                            colors.primary,
                            progress,
                          )
                        : colors.onSurfaceVariant;
                    spans.add(
                      TextSpan(
                        text: _words[index],
                        style: textStyle.copyWith(
                          color: color,
                          fontSize:
                              active &&
                                  (style == 'apple' ||
                                      animationStyle == 'spring_pop')
                              ? (textStyle.fontSize ?? 20) *
                                    (style == 'apple'
                                        ? 1.08
                                        : 1 +
                                              0.22 *
                                                  math.sin(
                                                    progress * math.pi * 3,
                                                  ) *
                                                  math.exp(-progress * 6))
                              : null,
                          letterSpacing:
                              animationStyle == 'focus_sharpen' && active
                              ? 0
                              : animationStyle == 'float_lift' && active
                              ? 0.1
                              : null,
                          shadows: active && glowIntensity > 0
                              ? [
                                  Shadow(
                                    color: glowColor.withValues(
                                      alpha: glowIntensity,
                                    ),
                                    blurRadius: 16 * glowIntensity,
                                  ),
                                ]
                              : null,
                        ),
                      ),
                    );
                  }
                  final isFluid = animationStyle == 'fluid_sweep';
                  final line = RichText(
                    textAlign: textAlign,
                    text: TextSpan(children: spans),
                  );
                  final rendered = isFluid
                      ? ShaderMask(
                          blendMode: BlendMode.srcIn,
                          shaderCallback: (bounds) => LinearGradient(
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                            colors: [
                              colors.primary.withValues(alpha: 0.38),
                              colors.primary,
                              Colors.white,
                            ],
                            stops: [0, animation.value.clamp(0.01, 1), 1],
                          ).createShader(bounds),
                          child: line,
                        )
                      : line;
                  return Align(alignment: alignment, child: rendered);
                },
              ),
              const SizedBox(height: 5),
              Text(
                'I found my way back home',
                textAlign: textAlign,
                style: textStyle.copyWith(
                  fontSize: (textStyle.fontSize ?? 20) * 0.66,
                  fontWeight: FontWeight.w500,
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
