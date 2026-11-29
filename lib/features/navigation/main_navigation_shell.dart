import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../themes/app_theme.dart';

class MainNavigationShell extends StatelessWidget {
  const MainNavigationShell({
    super.key,
    required this.navigationShell,
    this.onBranchSelected,
  });

  final StatefulNavigationShell navigationShell;
  final ValueChanged<int>? onBranchSelected;

  static const _destinations = [
    _NavigationDestination(Icons.graphic_eq_rounded, 'Атлас'),
    _NavigationDestination(Icons.event_available_rounded, 'Афиша'),
    _NavigationDestination(Icons.search_rounded, 'Поиск'),
    _NavigationDestination(Icons.library_music_rounded, 'Коллекция'),
    _NavigationDestination(Icons.person_rounded, 'Я'),
  ];

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final isWide =
          constraints.maxWidth >= 700 &&
          MediaQuery.sizeOf(context).shortestSide >= 600;
      return Scaffold(
        body: Row(
          children: [
            if (isWide)
              NavigationRail(
                selectedIndex: navigationShell.currentIndex,
                labelType: NavigationRailLabelType.all,
                groupAlignment: -0.55,
                leading: const Padding(
                  padding: EdgeInsets.only(top: 18, bottom: 30),
                  child: _BrandMark(size: 44),
                ),
                onDestinationSelected: _goToBranch,
                destinations: [
                  for (final destination in _destinations)
                    NavigationRailDestination(
                      icon: Icon(destination.icon),
                      selectedIcon: Icon(destination.icon),
                      label: Text(destination.label),
                    ),
                ],
              ),
            Expanded(child: navigationShell),
          ],
        ),
        bottomNavigationBar: isWide
            ? null
            : _SoundDock(
                selectedIndex: navigationShell.currentIndex,
                destinations: _destinations,
                onSelected: _goToBranch,
              ),
      );
    },
  );

  void _goToBranch(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
    onBranchSelected?.call(index);
  }
}

class _SoundDock extends StatelessWidget {
  const _SoundDock({
    required this.selectedIndex,
    required this.destinations,
    required this.onSelected,
  });

  final int selectedIndex;
  final List<_NavigationDestination> destinations;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
        child: Container(
          key: const Key('musico-sound-dock'),
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(23),
            border: Border.all(
              color: theme.colorScheme.outline.withValues(alpha: .58),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(
                  alpha: theme.brightness == Brightness.dark ? .24 : .08,
                ),
                blurRadius: 22,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            children: [
              for (var index = 0; index < destinations.length; index++)
                Expanded(
                  child: _DockDestination(
                    destination: destinations[index],
                    selected: index == selectedIndex,
                    reduceMotion: reduceMotion,
                    onTap: () => onSelected(index),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DockDestination extends StatelessWidget {
  const _DockDestination({
    required this.destination,
    required this.selected,
    required this.reduceMotion,
    required this.onTap,
  });

  final _NavigationDestination destination;
  final bool selected;
  final bool reduceMotion;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Tooltip(
      message: destination.label,
      child: Semantics(
        button: true,
        selected: selected,
        label: destination.label,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: AnimatedContainer(
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            margin: const EdgeInsets.symmetric(horizontal: 2),
            padding: const EdgeInsets.symmetric(vertical: 5),
            decoration: BoxDecoration(
              color: selected
                  ? AppTheme.accent.withValues(alpha: .15)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(selected ? 17 : 20),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  destination.icon,
                  size: 21,
                  color: selected
                      ? AppTheme.accent
                      : theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(height: 2),
                Text(
                  destination.label,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.fade,
                  style: TextStyle(
                    color: selected
                        ? AppTheme.accent
                        : theme.colorScheme.onSurfaceVariant,
                    fontSize: 9.5,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                    letterSpacing: -.1,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: AppTheme.accent,
      borderRadius: BorderRadius.circular(size * .33),
    ),
    child: Icon(
      Icons.graphic_eq_rounded,
      color: AppTheme.canvas,
      size: size * .6,
    ),
  );
}

class _NavigationDestination {
  const _NavigationDestination(this.icon, this.label);

  final IconData icon;
  final String label;
}
