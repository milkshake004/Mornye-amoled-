import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mornye/models/settings.dart';
import 'package:mornye/models/theme_settings.dart';
import 'package:mornye/providers/music_player_provider.dart';
import 'package:mornye/providers/settings_provider.dart';
import 'package:mornye/theme/mornye_theme.dart';
import 'package:mornye/utils/lyrics_parser.dart';
import 'package:mornye/widgets/lyrics_visual_settings.dart';
import 'package:mornye/widgets/lyrics_visual_style.dart';
import 'package:mornye/widgets/player_lyrics.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _sampleText = 'Hello world today';
const _sampleLyrics = ParsedLyrics(
  synced: true,
  wordSynced: true,
  plainText: '',
  lines: [
    LyricLine(
      time: Duration.zero,
      end: Duration(seconds: 3),
      text: _sampleText,
      romanization: 'he-lo werld',
      translation: 'Hola mundo',
      words: [
        LyricWord(
          time: Duration.zero,
          end: Duration(milliseconds: 500),
          text: 'Hello ',
        ),
        LyricWord(
          time: Duration(milliseconds: 500),
          end: Duration(milliseconds: 1000),
          text: 'world ',
        ),
        LyricWord(
          time: Duration(milliseconds: 1000),
          end: Duration(milliseconds: 1800),
          text: 'today',
        ),
      ],
    ),
  ],
);

void main() {
  group('lyrics font weight helpers', () {
    test('maps every persisted weight and computes lighter supplements', () {
      for (final value in [400, 500, 600, 700, 800]) {
        final primary = lyricsFontWeightFromInt(value);
        expect(primary.value, value);

        final rom = lyricsSupplementFontWeight(primary, translation: false);
        final trans = lyricsSupplementFontWeight(primary, translation: true);
        expect(rom.value, lessThan(primary.value));
        expect(trans.value, lessThanOrEqualTo(rom.value));
        expect(primary.value - rom.value, 100);
        expect(primary.value - trans.value, inInclusiveRange(100, 200));
      }
      expect(
        lyricsSupplementFontWeight(FontWeight.w700, translation: false),
        FontWeight.w600,
      );
      expect(
        lyricsSupplementFontWeight(FontWeight.w700, translation: true),
        FontWeight.w500,
      );
    });

    test('sets wght variation while preserving non-weight axes', () {
      final base = const TextStyle(
        fontFamily: 'Google Sans Flex',
        fontVariations: [FontVariation('ROND', 100)],
      );
      final styled = applyLyricsFont(
        base,
        fontFamily: null,
        googleFont: false,
        fontWeight: FontWeight.w800,
      );
      expect(styled.fontWeight, FontWeight.w800);
      expect(styled.fontVariations, contains(const FontVariation('ROND', 100)));
      expect(styled.fontVariations, contains(const FontVariation('wght', 800)));

      final replaced = applyLyricsFont(
        styled,
        fontFamily: 'Inter',
        googleFont: false,
        fontWeight: FontWeight.w400,
      );
      expect(replaced.fontWeight, FontWeight.w400);
      expect(
        replaced.fontVariations,
        contains(const FontVariation('wght', 400)),
      );
      expect(
        replaced.fontVariations!.where((v) => v.axis == 'wght'),
        hasLength(1),
      );
    });

    test('requests distinct GoogleFonts variants per weight', () async {
      GoogleFonts.config.allowRuntimeFetching = false;
      final errors = <Object>[];
      await runZonedGuarded(
        () async {
          final regular = applyLyricsFont(
            const TextStyle(fontSize: 20),
            fontFamily: 'Outfit',
            googleFont: true,
            fontWeight: FontWeight.w400,
          );
          final bold = applyLyricsFont(
            const TextStyle(fontSize: 20),
            fontFamily: 'Outfit',
            googleFont: true,
            fontWeight: FontWeight.w700,
          );
          final extraBold = applyLyricsFont(
            const TextStyle(fontSize: 20),
            fontFamily: 'Outfit',
            googleFont: true,
            fontWeight: FontWeight.w800,
          );
          expect(regular.fontFamily, isNot(equals(bold.fontFamily)));
          expect(bold.fontFamily, isNot(equals(extraBold.fontFamily)));
          expect(regular.fontFamily, contains('Outfit_regular'));
          expect(bold.fontFamily, contains('Outfit_700'));
          expect(extraBold.fontFamily, contains('Outfit_800'));
          expect(regular.fontWeight, FontWeight.w400);
          expect(bold.fontWeight, FontWeight.w700);
          expect(extraBold.fontWeight, FontWeight.w800);
          await Future<void>.delayed(const Duration(milliseconds: 20));
        },
        (error, _) => errors.add(error),
      );
      expect(
        errors.every(
          (error) => error.toString().contains('allowRuntimeFetching is false'),
        ),
        isTrue,
      );
    });
  });

  group('lyrics glow spec and color resolution', () {
    test('off disables all glow layers and shadows', () {
      final off = LyricsGlowSpec.of('off');
      expect(off.enabled, isFalse);
      expect(off.intensity, 0);
      expect(off.maxSigma, 0);
      expect(off.shadowsFor(Colors.white), isNull);
    });

    test('subtle, medium, and strong progress smoothly', () {
      final subtle = LyricsGlowSpec.of('subtle');
      final medium = LyricsGlowSpec.of('medium');
      final strong = LyricsGlowSpec.of('strong');
      expect(subtle.intensity, lessThan(medium.intensity));
      expect(medium.intensity, lessThan(strong.intensity));
      expect(subtle.maxSigma, lessThan(medium.maxSigma));
      expect(medium.maxSigma, lessThan(strong.maxSigma));
      expect(subtle.shadowsFor(Colors.white), isNotEmpty);
      expect(medium.shadowsFor(Colors.white), isNotEmpty);
      expect(strong.shadowsFor(Colors.white)!.length, greaterThan(2));
    });

    test('white always resolves to pure white, accent falls back to white', () {
      expect(
        resolveLyricsGlowColor(
          mode: 'white',
          artworkAccentColor: const Color(0xFF00AAFF),
        ),
        Colors.white,
      );
      expect(
        resolveLyricsGlowColor(mode: 'accent', artworkAccentColor: null),
        Colors.white,
      );
      final boosted = resolveLyricsGlowColor(
        mode: 'accent',
        artworkAccentColor: const Color(0xFF102060),
      );
      expect(boosted, isNot(Colors.white));
      expect(
        HSLColor.fromColor(boosted).hue,
        closeTo(HSLColor.fromColor(const Color(0xFF102060)).hue, 2.0),
      );
      expect(HSLColor.fromColor(boosted).lightness, greaterThan(0.55));
    });
  });

  group('word animation curves', () {
    test('word wave, spring pop, soft bloom, and focus sharpen settle cleanly', () {
      expect(lyricsWordWave(0), 0);
      expect(lyricsWordWave(0.5), 1);
      expect(lyricsWordWave(1), 0);

      expect(lyricsSpringPopScale(0), 1);
      expect(lyricsSpringPopScale(0.16), greaterThan(1.04));
      expect(lyricsSpringPopScale(0.16), lessThan(1.10));
      expect(lyricsSpringPopScale(1), 1);

      expect(lyricsSoftBloomScale(0), 1);
      expect(lyricsSoftBloomScale(0.5), closeTo(1.028, 0.001));
      expect(lyricsSoftBloomScale(1), 1);

      expect(lyricsFocusSharpenSigma(0), closeTo(1.8, 0.001));
      expect(
        lyricsFocusSharpenSigma(0.4),
        lessThan(lyricsFocusSharpenSigma(0)),
      );
      expect(lyricsFocusSharpenSigma(1), 0);
    });
  });

  group('SyncedLyricsView visual wiring', () {
    for (final level in ['off', 'subtle', 'medium', 'strong']) {
      testWidgets('wires glow level "$level" accurately in Mornye mode', (
        tester,
      ) async {
        final playback = StreamController<PlaybackState>.broadcast();
        final preview = ValueNotifier<Duration?>(null);
        addTearDown(playback.close);
        addTearDown(preview.dispose);
        final theme = MornyeTheme.build(
          Brightness.dark,
          accent: MornyeAccent.red,
        );
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              playbackStateProvider.overrideWith((ref) => playback.stream),
              initialSettingsProvider.overrideWithValue(
                AppSettings(
                  lyricsGlowLevel: level,
                  lyricsGlowColor: 'white',
                  lyricsWordAnimationStyle: 'fluid_sweep',
                  lyricsFontWeight: 800,
                ),
              ),
            ],
            child: MaterialApp(
              theme: theme,
              home: Scaffold(
                body: SyncedLyricsView(
                  lyrics: _sampleLyrics,
                  seekPreview: preview,
                  colorScheme: theme.colorScheme,
                  isActive: true,
                  showPronunciation: true,
                  showTranslation: true,
                ),
              ),
            ),
          ),
        );
        playback.add(
          PlaybackState(
            processingState: AudioProcessingState.ready,
            updatePosition: const Duration(milliseconds: 300),
          ),
        );
        await tester.pumpAndSettle();

        final customPaint = find.descendant(
          of: find.byWidgetPredicate(
            (w) => w is Semantics && w.properties.label == _sampleText,
          ),
          matching: find.byType(CustomPaint),
        );
        // ignore: avoid_dynamic_calls
        final painter = tester.widget<CustomPaint>(customPaint).painter!
            as dynamic;
        final expectedSpec = LyricsGlowSpec.of(level);
        // ignore: avoid_dynamic_calls
        expect(painter.glowSigma as double, expectedSpec.maxSigma);
        // ignore: avoid_dynamic_calls
        expect(painter.glowColor as Color, Colors.white);
        // ignore: avoid_dynamic_calls
        expect(painter.glowPainter == null, level == 'off');
        expect(tester.takeException(), isNull);
      });
    }

    for (final anim in [
      'default',
      'fluid_sweep',
      'spring_pop',
      'float_lift',
      'soft_bloom',
      'focus_sharpen',
    ]) {
      testWidgets('renders animation "$anim" with glow off and no exceptions', (
        tester,
      ) async {
        final playback = StreamController<PlaybackState>.broadcast();
        final preview = ValueNotifier<Duration?>(null);
        addTearDown(playback.close);
        addTearDown(preview.dispose);
        final theme = MornyeTheme.build(Brightness.dark);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              playbackStateProvider.overrideWith((ref) => playback.stream),
              initialSettingsProvider.overrideWithValue(
                AppSettings(
                  lyricsGlowLevel: 'off',
                  lyricsGlowColor: 'white',
                  lyricsWordAnimationStyle: anim,
                ),
              ),
            ],
            child: MaterialApp(
              theme: theme,
              home: Scaffold(
                body: SyncedLyricsView(
                  lyrics: _sampleLyrics,
                  seekPreview: preview,
                  colorScheme: theme.colorScheme,
                  isActive: true,
                  showPronunciation: false,
                  showTranslation: false,
                ),
              ),
            ),
          ),
        );
        playback.add(
          PlaybackState(
            processingState: AudioProcessingState.ready,
            updatePosition: const Duration(milliseconds: 250),
          ),
        );
        await tester.pumpAndSettle();

        final customPaint = find.descendant(
          of: find.byWidgetPredicate(
            (w) => w is Semantics && w.properties.label == _sampleText,
          ),
          matching: find.byType(CustomPaint),
        );
        // ignore: avoid_dynamic_calls
        final painter = tester.widget<CustomPaint>(customPaint).painter!
            as dynamic;
        // ignore: avoid_dynamic_calls
        expect(painter.glowSigma as double, 0);
        expect(tester.takeException(), isNull);
      });
    }
  });

  testWidgets('Glow color sheet renders white dot instead of primary red', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final theme = MornyeTheme.build(Brightness.dark, accent: MornyeAccent.red);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          initialSettingsProvider.overrideWithValue(
            const AppSettings(
              lyricsGlowLevel: 'medium',
              lyricsGlowColor: 'white',
            ),
          ),
          lyricsPreviewAnimationProvider.overrideWithValue(false),
        ],
        child: MaterialApp(
          theme: theme,
          home: const Scaffold(
            body: SingleChildScrollView(child: LyricsVisualSettings()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Glow color'));
    await tester.pumpAndSettle();

    final whiteOption = find.ancestor(
      of: find.text('White').last,
      matching: find.byType(Row),
    );
    final dot = find.descendant(
      of: whiteOption,
      matching: find.byWidgetPredicate((widget) {
        if (widget is! DecoratedBox) return false;
        final decoration = widget.decoration;
        return decoration is BoxDecoration &&
            decoration.shape == BoxShape.circle &&
            decoration.color == Colors.white;
      }),
    );
    expect(dot, findsOneWidget);
  });
}
