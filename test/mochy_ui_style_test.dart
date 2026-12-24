import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mornye/l10n/l10n.dart';
import 'package:mornye/models/download_history.dart';
import 'package:mornye/models/theme_settings.dart';
import 'package:mornye/models/track.dart';
import 'package:mornye/models/unified_library_item.dart';
import 'package:mornye/providers/home_recommendations_provider.dart';
import 'package:mornye/providers/library_mixes_provider.dart';
import 'package:mornye/providers/theme_provider.dart';
import 'package:mornye/screens/home_tab.dart';
import 'package:mornye/screens/settings/appearance_settings_page.dart';
import 'package:mornye/services/listening_statistics.dart';
import 'package:mornye/theme/mochy_theme.dart';
import 'package:mornye/theme/mornye_theme.dart';
import 'package:mornye/widgets/mochy_chrome.dart';
import 'package:shared_preferences/shared_preferences.dart';

UnifiedLibraryItem _libraryTrack(
  String id,
  String title,
  String artist,
  String format,
) => UnifiedLibraryItem.fromDownloadHistory(
  DownloadHistoryItem(
    id: id,
    trackName: title,
    artistName: artist,
    albumName: '$title Album',
    coverUrl: null,
    filePath: '/music/$id.${format.toLowerCase()}',
    format: format,
    downloadedAt: DateTime(2026, 12, 20),
    service: 'local',
  ),
);

void main() {
  group('Mochy theme and persistence', () {
    test('AppThemeStyle.mochy persists and restores cleanly', () {
      expect(themeStyleFromString('mochy'), AppThemeStyle.mochy);
      final settings = const ThemeSettings(style: AppThemeStyle.mochy);
      final decoded = ThemeSettings.fromJson(settings.toJson());
      expect(decoded.style, AppThemeStyle.mochy);
    });

    test('MochyTheme uses true AMOLED black and white/gray inks', () {
      final theme = MochyTheme.build();
      expect(theme.scaffoldBackgroundColor, Colors.black);
      expect(theme.colorScheme.surface, Colors.black);
      expect(theme.colorScheme.onSurface, Colors.white);
      expect(theme.colorScheme.onSurfaceVariant, MochyTheme.secondaryText);
      expect(theme.extension<MochyTheme>(), isNotNull);
      expect(theme.extension<MornyeTheme>(), isNull);
    });
  });

  group('Mochy floating chrome', () {
    testWidgets('MochyGlassPill applies ClipRRect and live BackdropFilter', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: MochyTheme.build(),
          home: Scaffold(
            body: MochyGlassPill(
              borderRadius: BorderRadius.circular(24),
              child: const SizedBox(width: 200, height: 64),
            ),
          ),
        ),
      );
      expect(
        find.descendant(
          of: find.byType(MochyGlassPill),
          matching: find.byType(ClipRRect),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(MochyGlassPill),
          matching: find.byType(BackdropFilter),
        ),
        findsOneWidget,
      );
    });

    testWidgets(
      'MochyNavigationBar highlights selected tab and forwards taps',
      (tester) async {
        var selected = 0;
        await tester.pumpWidget(
          StatefulBuilder(
            builder: (context, setState) => MaterialApp(
              theme: MochyTheme.build(),
              home: Scaffold(
                body: MochyNavigationBar(
                  selectedIndex: selected,
                  onDestinationSelected: (index) =>
                      setState(() => selected = index),
                  destinations: const [
                    NavigationDestination(
                      icon: Icon(Icons.home_outlined),
                      selectedIcon: Icon(Icons.home),
                      label: 'Home',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.search),
                      label: 'Search',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.library_music_outlined),
                      selectedIcon: Icon(Icons.library_music),
                      label: 'Library',
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        expect(find.byKey(const ValueKey('mochy-nav-bar')), findsOneWidget);
        await tester.tap(find.byIcon(Icons.search));
        await tester.pumpAndSettle();
        expect(selected, 1);
      },
    );

    testWidgets('Appearance settings lists and selects Mochy', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final container = ProviderContainer();
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: MochyTheme.build(),
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const AppearanceSettingsPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Material'), findsOneWidget);
      expect(find.text('Mornye'), findsOneWidget);
      expect(find.text('Mochy'), findsOneWidget);
      await tester.tap(find.text('Mochy'));
      await tester.pumpAndSettle();
      expect(container.read(themeProvider).style, AppThemeStyle.mochy);
      expect(tester.takeException(), isNull);
    });
  });

  group('Mochy Home screen layout', () {
    testWidgets(
      'renders real Home sections, codec badges, and ranked Most Played',
      (tester) async {
        tester.view.physicalSize = const Size(430, 1800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final quick = [
          _libraryTrack('1', 'Track One', 'Artist A', 'FLAC'),
          _libraryTrack('2', 'Track Two', 'Artist B', 'ALAC'),
          _libraryTrack('3', 'Track Three', 'Artist C', 'OPUS'),
        ];
        final repeat = [
          for (final item in quick)
            (
              track: ListeningTrack(
                key: item.filePath,
                title: item.trackName,
                artist: item.artistName,
                album: item.albumName,
                artwork: null,
              ),
              item: item,
            ),
        ];
        const recs = [
          Track(
            id: 'rec-1',
            name: 'Suggested Song',
            artistName: 'Suggested Artist',
            albumName: 'Suggested Album',
            duration: 210,
            source: 'test',
          ),
        ];

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              homeQuickSongsProvider.overrideWith((ref) async => quick),
              homeRecentlyPlayedProvider.overrideWith((ref) async => repeat),
              homeOnRepeatProvider.overrideWith((ref) async => repeat),
              homeRecommendationsProvider.overrideWith((ref) async => recs),
              homeLibraryAlbumsProvider.overrideWith((ref) async => const []),
              libraryMixesProvider.overrideWith((ref) async => const []),
            ],
            child: MaterialApp(
              theme: MochyTheme.build(),
              locale: const Locale('en'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const HomeTab(mode: HomeTabMode.browse),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Start listening now'), findsOneWidget);
        expect(find.text('Recently Played'), findsOneWidget);
        expect(find.text('FOR YOU'), findsOneWidget);
        expect(find.text('Recommended for you'), findsOneWidget);
        expect(find.text('Most Played'), findsOneWidget);
        expect(find.text('History'), findsOneWidget);
        expect(find.text('FLAC'), findsWidgets);
        expect(find.text('ALAC'), findsWidgets);
        expect(find.text('OPUS'), findsWidgets);
        expect(find.text('1'), findsOneWidget);
        expect(find.text('2'), findsOneWidget);
        expect(find.text('3'), findsOneWidget);
        expect(find.byKey(const ValueKey('mochy-profile-button')), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
