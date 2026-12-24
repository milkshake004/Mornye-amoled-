part of 'home_tab.dart';

/// Pure AMOLED frosted-glass Home view for [AppThemeStyle.mochy].
///
/// Maps exclusively to Mornye's real Home data providers and playback/menu
/// handlers — never invents placeholder tracks.
class _MochyHomeView extends ConsumerWidget {
  const _MochyHomeView({required this.scrollController});

  final ScrollController scrollController;

  static const double _horizontalPadding = 16;
  static const double _rowCoverSize = 54;
  static const double _rowCoverRadius = 11;
  static const double _carouselCoverSize = 162;
  static const double _carouselCoverRadius = 18;
  static const double _sectionGap = 28;
  static const double _headingGap = 14;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quickSongs =
        ref.watch(homeQuickSongsProvider.select((s) => s.value)) ??
        const <UnifiedLibraryItem>[];
    final recentlyPlayed =
        ref.watch(homeRecentlyPlayedProvider.select((s) => s.value)) ??
        const <HomeRepeatTrack>[];
    final mostPlayed =
        ref.watch(homeOnRepeatProvider.select((s) => s.value)) ??
        const <HomeRepeatTrack>[];
    final recommendations =
        ref.watch(homeRecommendationsProvider.select((s) => s.value)) ??
        const <Track>[];
    final libraryAlbums =
        ref.watch(homeLibraryAlbumsProvider.select((s) => s.value)) ??
        const <LibraryBrowseEntry>[];
    final mixes = ref.watch(playerUiEnabledProvider)
        ? ref.watch(libraryMixesProvider.select((s) => s.value)) ??
              const <LibraryMixView>[]
        : const <LibraryMixView>[];

    final hasContent =
        quickSongs.isNotEmpty ||
        recentlyPlayed.isNotEmpty ||
        mostPlayed.isNotEmpty ||
        recommendations.isNotEmpty ||
        libraryAlbums.isNotEmpty ||
        mixes.isNotEmpty;

    final topInset = MediaQuery.paddingOf(context).top;
    final bottomInset =
        context.navBarBottomInset +
        MochyTheme.bottomNavHeight +
        MochyTheme.miniPlayerHeight +
        MochyTheme.barGap +
        MochyTheme.bottomMargin +
        24;
    // Scaffold with extendBody already includes floating bar height in
    // MediaQuery.padding.bottom on main shell, so avoid double-padding while
    // guaranteeing comfortable clearance even in isolated widget tests.
    final effectiveBottomInset = math.max(
      context.navBarBottomInset + 20,
      bottomInset - MochyTheme.bottomNavHeight - MochyTheme.miniPlayerHeight,
    );

    return Scaffold(
      backgroundColor: MochyTheme.scaffoldBackground,
      body: AppRefreshIndicator(
        onRefresh: () async {
          ref.invalidate(homeQuickSongsProvider);
          ref.invalidate(homeRecentlyPlayedProvider);
          ref.invalidate(homeOnRepeatProvider);
          ref.invalidate(homeLibraryAlbumsProvider);
          ref.invalidate(homeRecommendationsProvider);
          ref.invalidate(libraryMixesProvider);
        },
        child: CustomScrollView(
          controller: scrollController,
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          slivers: [
            SliverPersistentHeader(
              pinned: true,
              delegate: _MochyHomeHeaderDelegate(
                topInset: topInset,
                onOpenSettings: () =>
                    ShellNavigationService.requestTab(ShellTab.settings),
              ),
            ),
            const SliverToBoxAdapter(child: _HomeStatusLine()),
            const SliverToBoxAdapter(child: AppCrashBanner()),
            if (quickSongs.isNotEmpty) ...[
              const SliverToBoxAdapter(
                child: _MochySectionHeader(
                  title: 'Start listening now',
                  padding: EdgeInsets.fromLTRB(
                    _horizontalPadding,
                    12,
                    _horizontalPadding,
                    _headingGap,
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: _MochyPagedTrackColumns(
                  itemCount: quickSongs.length,
                  rowBuilder: (context, index) {
                    final item = quickSongs[index];
                    return _MochyTrackRow(
                      title: item.trackName,
                      subtitle: item.artistName,
                      codec: _mochyCodecBadge(item),
                      cover: _mochyLibraryCover(
                        context,
                        item,
                        _rowCoverSize,
                      ),
                      onTap: () => _homePlayLibraryItems(
                        context,
                        ref,
                        quickSongs,
                        index,
                      ),
                      onMenu: () => TrackCollectionQuickActions
                          .showTrackOptionsSheet(
                        context,
                        ref,
                        item.toTrack(),
                        hasLocalPlaybackCandidate: true,
                      ),
                    );
                  },
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: _sectionGap)),
            ],
            if (recentlyPlayed.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: _MochySectionHeader(
                  title: 'Recently Played',
                  showChevron: true,
                  onTap: () =>
                      ShellNavigationService.requestTab(ShellTab.library),
                  padding: const EdgeInsets.fromLTRB(
                    _horizontalPadding,
                    0,
                    _horizontalPadding,
                    _headingGap,
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: _MochyCarousel(
                  itemCount: recentlyPlayed.length,
                  itemBuilder: (context, index) {
                    final entry = recentlyPlayed[index];
                    final title = entry.track.album.isNotEmpty
                        ? entry.track.album
                        : entry.track.title;
                    return _MochyAlbumCard(
                      title: title,
                      subtitle: entry.track.artist,
                      cover: _mochyRepeatCover(
                        context,
                        entry,
                        _carouselCoverSize,
                      ),
                      onTap: () =>
                          _homePlayRepeatTracks(ref, recentlyPlayed, index),
                    );
                  },
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: _sectionGap)),
            ] else if (libraryAlbums.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: _MochySectionHeader(
                  title: 'Recently Played',
                  showChevron: true,
                  onTap: () =>
                      ShellNavigationService.requestTab(ShellTab.library),
                  padding: const EdgeInsets.fromLTRB(
                    _horizontalPadding,
                    0,
                    _horizontalPadding,
                    _headingGap,
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: _MochyCarousel(
                  itemCount: libraryAlbums.length,
                  itemBuilder: (context, index) {
                    final album = libraryAlbums[index];
                    return _MochyAlbumCard(
                      title: album.name,
                      subtitle: album.artist,
                      cover: _LibraryAlbumArt(
                        album: album,
                        builder: (context, artUri) => PlayerArtwork(
                          artUri: artUri,
                          colorScheme: Theme.of(context).colorScheme,
                          cacheWidth:
                              (_carouselCoverSize *
                                      MediaQuery.devicePixelRatioOf(context))
                                  .round(),
                          iconSize: 34,
                        ),
                      ),
                      onTap: () => _openHomeLibraryAlbum(context, album),
                    );
                  },
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: _sectionGap)),
            ],
            if (recommendations.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: _MochySectionHeader(
                  eyebrow: 'FOR YOU',
                  title: 'Recommended for you',
                  showChevron: true,
                  onTap: () => pushPage<void>(
                    context,
                    (_) => const _HomeRecommendedPage(),
                  ),
                  padding: const EdgeInsets.fromLTRB(
                    _horizontalPadding,
                    0,
                    _horizontalPadding,
                    _headingGap,
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: _MochyPagedTrackColumns(
                  itemCount: recommendations.length,
                  rowBuilder: (context, index) {
                    final track = recommendations[index];
                    return _MochyTrackRow(
                      title: track.name,
                      subtitle: track.artistName,
                      cover: PlayerArtwork(
                        artUri: track.coverUrl,
                        colorScheme: Theme.of(context).colorScheme,
                        cacheWidth:
                            (_rowCoverSize *
                                    MediaQuery.devicePixelRatioOf(context))
                                .round(),
                        iconSize: 22,
                      ),
                      onTap: () => downloadSingleTrack(context, ref, track),
                      onMenu: () => TrackCollectionQuickActions
                          .showTrackOptionsSheet(
                        context,
                        ref,
                        track,
                      ),
                    );
                  },
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: _sectionGap)),
            ],
            if (mostPlayed.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: _MochySectionHeader(
                  title: 'Most Played',
                  showChevron: true,
                  onTap: () => pushPage<void>(
                    context,
                    (_) => const ListeningStatisticsScreen(),
                  ),
                  padding: const EdgeInsets.fromLTRB(
                    _horizontalPadding,
                    0,
                    _horizontalPadding,
                    _headingGap,
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: _MochyPagedTrackColumns(
                  itemCount: mostPlayed.length,
                  rowBuilder: (context, index) {
                    final entry = mostPlayed[index];
                    return _MochyTrackRow(
                      rank: index + 1,
                      title: entry.track.title,
                      subtitle: entry.track.artist,
                      codec: _mochyCodecBadge(entry.item),
                      cover: _mochyRepeatCover(
                        context,
                        entry,
                        _rowCoverSize,
                      ),
                      onTap: () =>
                          _homePlayRepeatTracks(ref, mostPlayed, index),
                      onMenu: entry.item == null
                          ? null
                          : () => TrackCollectionQuickActions
                                .showTrackOptionsSheet(
                              context,
                              ref,
                              entry.item!.toTrack(),
                              hasLocalPlaybackCandidate: true,
                            ),
                    );
                  },
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: _sectionGap)),
            ],
            if (recentlyPlayed.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: _MochySectionHeader(
                  title: 'History',
                  showChevron: true,
                  onTap: () => pushPage<void>(
                    context,
                    (_) => const ListeningStatisticsScreen(),
                  ),
                  padding: const EdgeInsets.fromLTRB(
                    _horizontalPadding,
                    0,
                    _horizontalPadding,
                    _headingGap,
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: _MochyPagedTrackColumns(
                  itemCount: recentlyPlayed.length,
                  rowBuilder: (context, index) {
                    final entry = recentlyPlayed[index];
                    return _MochyTrackRow(
                      title: entry.track.title,
                      subtitle: entry.track.artist,
                      codec: _mochyCodecBadge(entry.item),
                      cover: _mochyRepeatCover(
                        context,
                        entry,
                        _rowCoverSize,
                      ),
                      onTap: () =>
                          _homePlayRepeatTracks(ref, recentlyPlayed, index),
                      onMenu: entry.item == null
                          ? null
                          : () => TrackCollectionQuickActions
                                .showTrackOptionsSheet(
                              context,
                              ref,
                              entry.item!.toTrack(),
                              hasLocalPlaybackCandidate: true,
                            ),
                    );
                  },
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: _sectionGap)),
            ],
            if (mixes.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: _MochySectionHeader(
                  title: 'Made for you',
                  showChevron: true,
                  onTap: () =>
                      pushPage<void>(context, (_) => const _HomeTopPicksPage()),
                  padding: const EdgeInsets.fromLTRB(
                    _horizontalPadding,
                    0,
                    _horizontalPadding,
                    _headingGap,
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: _MochyCarousel(
                  itemCount: mixes.length,
                  itemBuilder: (context, index) {
                    final view = mixes[index];
                    return _MochyAlbumCard(
                      title: view.mix.label,
                      subtitle: '${view.items.length} songs',
                      cover: LibraryMixCover(
                        items: view.items,
                        size: _carouselCoverSize,
                      ),
                      onTap: () => pushCardPage<void>(
                        context,
                        (_) => LibraryMixScreen(view: view),
                      ),
                    );
                  },
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: _sectionGap)),
            ],
            if (recentlyPlayed.isNotEmpty && libraryAlbums.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: _MochySectionHeader(
                  title: 'From your Library',
                  showChevron: true,
                  onTap: () =>
                      ShellNavigationService.requestTab(ShellTab.library),
                  padding: const EdgeInsets.fromLTRB(
                    _horizontalPadding,
                    0,
                    _horizontalPadding,
                    _headingGap,
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: _MochyCarousel(
                  itemCount: libraryAlbums.length,
                  itemBuilder: (context, index) {
                    final album = libraryAlbums[index];
                    return _MochyAlbumCard(
                      title: album.name,
                      subtitle: album.artist,
                      cover: _LibraryAlbumArt(
                        album: album,
                        builder: (context, artUri) => PlayerArtwork(
                          artUri: artUri,
                          colorScheme: Theme.of(context).colorScheme,
                          cacheWidth:
                              (_carouselCoverSize *
                                      MediaQuery.devicePixelRatioOf(context))
                                  .round(),
                          iconSize: 34,
                        ),
                      ),
                      onTap: () => _openHomeLibraryAlbum(context, album),
                    );
                  },
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: _sectionGap)),
            ],
            if (!hasContent)
              const SliverToBoxAdapter(child: _MochyEmptyHomeState()),
            NavBarSliverSpacer(bottomInset: effectiveBottomInset),
          ],
        ),
      ),
    );
  }
}

class _MochyHomeHeaderDelegate extends SliverPersistentHeaderDelegate {
  const _MochyHomeHeaderDelegate({
    required this.topInset,
    required this.onOpenSettings,
  });

  final double topInset;
  final VoidCallback onOpenSettings;

  static const double _barHeight = 58;

  @override
  double get minExtent => topInset + _barHeight;

  @override
  double get maxExtent => topInset + _barHeight;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final t = ((shrinkOffset) / 36.0).clamp(0.0, 1.0);
    final showTitle = t > 0.25 || overlapsContent;
    final header = Container(
      height: minExtent,
      padding: EdgeInsets.fromLTRB(16, topInset + 4, 16, 4),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: showTitle ? 0.68 : 0.0),
      ),
      child: Row(
        children: [
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              layoutBuilder: (currentChild, previousChildren) => Stack(
                alignment: Alignment.centerLeft,
                children: [
                  ...previousChildren,
                  ?currentChild,
                ],
              ),
              child: showTitle
                  ? const Text(
                      'Home',
                      key: ValueKey('mochy-home-title'),
                      style: TextStyle(
                        color: MochyTheme.primaryText,
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.7,
                        height: 1.1,
                      ),
                    )
                  : Align(
                      key: const ValueKey('mochy-home-logo'),
                      alignment: Alignment.centerLeft,
                      child: Image.asset(
                        'assets/brand/logo/png/mornye-lockup-horizontal-white@1x.png',
                        height: 24,
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => const Icon(
                          Icons.play_arrow_rounded,
                          color: MochyTheme.primaryText,
                          size: 32,
                        ),
                      ),
                    ),
            ),
          ),
          MochyCircleButton(
            key: const ValueKey('mochy-profile-button'),
            icon: Icons.person_outline_rounded,
            size: 40,
            iconSize: 21,
            blur: true,
            tooltip: context.l10n.settingsTitle,
            onPressed: onOpenSettings,
          ),
        ],
      ),
    );
    if (!showTitle) return header;
    return ClipRect(
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: header,
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _MochyHomeHeaderDelegate oldDelegate) =>
      oldDelegate.topInset != topInset ||
      oldDelegate.onOpenSettings != onOpenSettings;
}

class _MochySectionHeader extends StatelessWidget {
  const _MochySectionHeader({
    this.eyebrow,
    required this.title,
    this.showChevron = false,
    this.onTap,
    required this.padding,
  });

  final String? eyebrow;
  final String title;
  final bool showChevron;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (eyebrow != null) ...[
          Text(
            eyebrow!.toUpperCase(),
            style: const TextStyle(
              color: MochyTheme.secondaryText,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.0,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 2),
        ],
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: MochyTheme.primaryText,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                  height: 1.15,
                ),
              ),
            ),
            if (showChevron) ...[
              const SizedBox(width: 4),
              const Padding(
                padding: EdgeInsets.only(top: 2),
                child: Icon(
                  Icons.chevron_right_rounded,
                  color: MochyTheme.secondaryText,
                  size: 20,
                ),
              ),
            ],
          ],
        ),
      ],
    );
    return Padding(
      padding: padding,
      child: onTap == null
          ? content
          : GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onTap,
              child: content,
            ),
    );
  }
}

/// Horizontal scrollable columns of up to 3 stacked track rows, leaving the
/// next column peeking on the right edge like the Mochy screenshots.
class _MochyPagedTrackColumns extends StatelessWidget {
  const _MochyPagedTrackColumns({
    required this.itemCount,
    required this.rowBuilder,
  });

  final int itemCount;
  final Widget Function(BuildContext context, int index) rowBuilder;

  static const int _rowsPerColumn = 3;
  static const double _rowHeight = 64;
  static const double _rowGap = 8;

  @override
  Widget build(BuildContext context) {
    final columnCount = (itemCount + _rowsPerColumn - 1) ~/ _rowsPerColumn;
    if (columnCount <= 0) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, constraints) {
        final columnWidth = columnCount == 1
            ? constraints.maxWidth - 32
            : (constraints.maxWidth - 46).clamp(260.0, 380.0);
        return SizedBox(
          height: _rowHeight * _rowsPerColumn + _rowGap * (_rowsPerColumn - 1),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(
              horizontal: _MochyHomeView._horizontalPadding,
            ),
            itemCount: columnCount,
            separatorBuilder: (_, _) => const SizedBox(width: 14),
            itemBuilder: (context, colIndex) {
              final start = colIndex * _rowsPerColumn;
              return SizedBox(
                width: columnWidth,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var offset = 0; offset < _rowsPerColumn; offset++) ...[
                      if (offset > 0) const SizedBox(height: _rowGap),
                      if (start + offset < itemCount)
                        SizedBox(
                          height: _rowHeight,
                          child: rowBuilder(context, start + offset),
                        )
                      else
                        const SizedBox(height: _rowHeight),
                    ],
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _MochyTrackRow extends StatelessWidget {
  const _MochyTrackRow({
    this.rank,
    required this.title,
    required this.subtitle,
    this.codec,
    required this.cover,
    required this.onTap,
    this.onMenu,
  });

  final int? rank;
  final String title;
  final String subtitle;
  final String? codec;
  final Widget cover;
  final VoidCallback onTap;
  final VoidCallback? onMenu;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Row(
          children: [
            if (rank != null)
              SizedBox(
                width: 28,
                child: Text(
                  '$rank',
                  style: const TextStyle(
                    color: MochyTheme.primaryText,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ClipRRect(
              borderRadius: BorderRadius.circular(
                _MochyHomeView._rowCoverRadius,
              ),
              child: SizedBox(
                width: _MochyHomeView._rowCoverSize,
                height: _MochyHomeView._rowCoverSize,
                child: cover,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: MochyTheme.primaryText,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.2,
                            height: 1.2,
                          ),
                        ),
                      ),
                      if (codec != null) ...[
                        const SizedBox(width: 7),
                        _MochyCodecBadge(label: codec!),
                      ],
                    ],
                  ),
                  if (subtitle.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: MochyTheme.secondaryText,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w400,
                        height: 1.2,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (onMenu != null) ...[
              const SizedBox(width: 8),
              MochyCircleButton(
                icon: Icons.more_horiz_rounded,
                size: 32,
                iconSize: 18,
                onPressed: onMenu,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MochyCodecBadge extends StatelessWidget {
  const _MochyCodecBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: MochyTheme.codecBadgeBorder, width: 0.9),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: MochyTheme.secondaryText,
          fontSize: 9,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.4,
          height: 1.0,
        ),
      ),
    );
  }
}

class _MochyCarousel extends StatelessWidget {
  const _MochyCarousel({
    required this.itemCount,
    required this.itemBuilder,
  });

  final int itemCount;
  final Widget Function(BuildContext context, int index) itemBuilder;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: _MochyHomeView._carouselCoverSize + 56,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: _MochyHomeView._horizontalPadding,
        ),
        itemCount: itemCount,
        separatorBuilder: (_, _) => const SizedBox(width: 14),
        itemBuilder: itemBuilder,
      ),
    );
  }
}

class _MochyAlbumCard extends StatelessWidget {
  const _MochyAlbumCard({
    required this.title,
    required this.subtitle,
    required this.cover,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final Widget cover;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: _MochyHomeView._carouselCoverSize,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(
                _MochyHomeView._carouselCoverRadius,
              ),
              child: SizedBox(
                width: _MochyHomeView._carouselCoverSize,
                height: _MochyHomeView._carouselCoverSize,
                child: cover,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: MochyTheme.primaryText,
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.2,
                height: 1.2,
              ),
            ),
            if (subtitle.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: MochyTheme.secondaryText,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w400,
                  height: 1.2,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MochyEmptyHomeState extends StatelessWidget {
  const _MochyEmptyHomeState();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 40, 16, 24),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: MochyTheme.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: MochyTheme.glassBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Your Home is ready',
              style: TextStyle(
                color: MochyTheme.primaryText,
                fontSize: 20,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Play tracks or add music to your library to populate Start listening now, Recently Played, and Most Played.',
              style: TextStyle(
                color: MochyTheme.secondaryText,
                fontSize: 14,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 18),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.black,
                  ),
                  onPressed: () =>
                      ShellNavigationService.requestTab(ShellTab.search),
                  child: const Text('Explore music'),
                ),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: MochyTheme.codecBadgeBorder),
                  ),
                  onPressed: () =>
                      ShellNavigationService.requestTab(ShellTab.library),
                  child: const Text('Open library'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

Widget _mochyLibraryCover(
  BuildContext context,
  UnifiedLibraryItem item,
  double size,
) => _homeLibraryCover(
  item,
  Theme.of(context).colorScheme,
  size,
  (size * MediaQuery.devicePixelRatioOf(context)).round(),
);

Widget _mochyRepeatCover(
  BuildContext context,
  HomeRepeatTrack entry,
  double size,
) => entry.item != null
    ? _mochyLibraryCover(context, entry.item!, size)
    : PlayerArtwork(
        artUri: entry.track.artwork,
        colorScheme: Theme.of(context).colorScheme,
        cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).round(),
        iconSize: size > 100 ? 34 : 22,
      );

String? _mochyCodecBadge(UnifiedLibraryItem? item) {
  if (item == null) return null;
  const known = {
    'FLAC',
    'ALAC',
    'OPUS',
    'AAC',
    'MP3',
    'OGG',
    'WAV',
    'AIFF',
    'DSD',
    'M4A',
    'PCM',
  };
  final raw = (item.historyItem?.format ?? item.localItem?.format ?? '')
      .trim()
      .toUpperCase();
  if (raw.isNotEmpty) {
    final normalized = raw.replaceAll('.', '').split(RegExp(r'[\s/_-]')).first;
    if (known.contains(normalized)) {
      return normalized == 'M4A' ? 'AAC' : normalized;
    }
    if (normalized.isNotEmpty && normalized.length <= 5) return normalized;
  }
  final path = item.filePath;
  final dot = path.lastIndexOf('.');
  if (dot >= 0 && dot < path.length - 1) {
    final ext = path.substring(dot + 1).trim().toUpperCase();
    if (known.contains(ext)) {
      return ext == 'M4A' ? 'AAC' : ext;
    }
  }
  return null;
}
