import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';
import 'package:mornye/theme/mochy_theme.dart';

/// Frosted-glass pill surface used by Mochy's floating mini-player, bottom
/// navigation capsule, and circular translucent header controls.
class MochyGlassPill extends StatelessWidget {
  const MochyGlassPill({
    super.key,
    required this.borderRadius,
    required this.child,
    this.blur = true,
    this.fill = MochyTheme.glassFill,
    this.borderColor = MochyTheme.glassBorder,
    this.borderWidth = 0.85,
  });

  final BorderRadius borderRadius;
  final Widget child;
  final bool blur;
  final Color fill;
  final Color borderColor;
  final double borderWidth;

  static final ImageFilter _blurFilter = ImageFilter.blur(
    sigmaX: MochyTheme.blurSigma,
    sigmaY: MochyTheme.blurSigma,
  );

  @override
  Widget build(BuildContext context) {
    final surface = DecoratedBox(
      decoration: BoxDecoration(
        color: blur ? fill : MochyTheme.glassFillOpaque,
        borderRadius: borderRadius,
        border: Border.all(color: borderColor, width: borderWidth),
        gradient: blur
            ? LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.white.withValues(alpha: 0.08),
                  Colors.white.withValues(alpha: 0.01),
                ],
              )
            : null,
      ),
      child: child,
    );
    return ClipRRect(
      borderRadius: borderRadius,
      child: blur
          ? BackdropFilter(filter: _blurFilter, child: surface)
          : surface,
    );
  }
}

/// Floating frosted-glass bottom navigation capsule matching the Mochy
/// screenshots: evenly spaced tab icons with a soft translucent pill behind
/// the active bright white icon.
class MochyNavigationBar extends StatelessWidget {
  const MochyNavigationBar({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onDestinationSelected,
    this.blur = true,
  });

  final List<NavigationDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final bool blur;

  @override
  Widget build(BuildContext context) {
    return MochyGlassPill(
      key: const ValueKey('mochy-nav-bar'),
      borderRadius: BorderRadius.circular(MochyTheme.bottomNavHeight / 2),
      blur: blur,
      child: SizedBox(
        height: MochyTheme.bottomNavHeight,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          child: Row(
            children: [
              for (var index = 0; index < destinations.length; index++)
                Expanded(
                  child: _MochyNavItem(
                    destination: destinations[index],
                    selected: index == selectedIndex,
                    onTap: () => onDestinationSelected(index),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MochyNavItem extends StatelessWidget {
  const _MochyNavItem({
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  final NavigationDestination destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final iconColor = selected
        ? MochyTheme.primaryText
        : Colors.white.withValues(alpha: 0.72);
    final icon = selected
        ? (destination.selectedIcon ?? destination.icon)
        : destination.icon;
    return Semantics(
      button: true,
      selected: selected,
      label: destination.label,
      child: Tooltip(
        message: destination.tooltip ?? destination.label,
        excludeFromSemantics: true,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: onTap,
            splashColor: Colors.white.withValues(alpha: 0.08),
            highlightColor: Colors.white.withValues(alpha: 0.05),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              decoration: BoxDecoration(
                color: selected
                    ? MochyTheme.glassActivePill
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(999),
              ),
              alignment: Alignment.center,
              child: IconTheme(
                data: IconThemeData(color: iconColor, size: 25),
                child: icon,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Outer stacked chrome hosting the floating frosted-glass mini-player and
/// bottom navigation capsule over scrolling content.
class MochyFloatingChrome extends StatelessWidget {
  const MochyFloatingChrome({
    super.key,
    required this.miniPlayer,
    required this.navigationBar,
    this.showBar = true,
  });

  final Widget miniPlayer;
  final Widget navigationBar;
  final bool showBar;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return Stack(
      alignment: Alignment.bottomCenter,
      children: [
        // Subtle gradient only behind the system gesture area so scrolled
        // artwork stays vivid and visibly blurs behind both pills.
        if (bottomInset > 0)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: bottomInset + MochyTheme.bottomMargin + 12,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.0),
                      Colors.black.withValues(alpha: 0.65),
                    ],
                  ),
                ),
              ),
            ),
          ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.only(bottom: MochyTheme.bottomMargin),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                miniPlayer,
                if (showBar)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: MochyTheme.barMargin,
                    ),
                    child: navigationBar,
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Compact circular dark translucent button matching Mochy's profile and `...`
/// track menu buttons.
class MochyCircleButton extends StatelessWidget {
  const MochyCircleButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.size = 34,
    this.iconSize = 18,
    this.tooltip,
    this.blur = false,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final double size;
  final double iconSize;
  final String? tooltip;
  final bool blur;

  @override
  Widget build(BuildContext context) {
    final button = Material(
      color: Colors.transparent,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onPressed,
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(
            icon,
            size: iconSize,
            color: MochyTheme.primaryText,
          ),
        ),
      ),
    );
    final wrapped = blur
        ? MochyGlassPill(
            borderRadius: BorderRadius.circular(size / 2),
            fill: Colors.white.withValues(alpha: 0.10),
            borderColor: Colors.white.withValues(alpha: 0.12),
            child: button,
          )
        : DecoratedBox(
            decoration: const BoxDecoration(
              color: MochyTheme.menuButtonFill,
              shape: BoxShape.circle,
            ),
            child: button,
          );
    return tooltip == null
        ? wrapped
        : Tooltip(message: tooltip!, child: wrapped);
  }
}
