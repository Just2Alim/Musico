import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class MainNavigationShell extends StatelessWidget {
  const MainNavigationShell({
    super.key,
    required this.navigationShell,
    this.onBranchSelected,
  });

  final StatefulNavigationShell navigationShell;
  final ValueChanged<int>? onBranchSelected;

  static const _destinations = [
    _NavigationDestination(Icons.home_outlined, Icons.home_rounded, 'Главная'),
    _NavigationDestination(Icons.search_rounded, Icons.search_rounded, 'Поиск'),
    _NavigationDestination(
      Icons.library_music_outlined,
      Icons.library_music_rounded,
      'Медиатека',
    ),
    _NavigationDestination(
      Icons.person_outline_rounded,
      Icons.person_rounded,
      'Аккаунт',
    ),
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
                leading: Padding(
                  padding: const EdgeInsets.only(top: 18, bottom: 30),
                  child: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF65E6AE), Color(0xFF25B982)],
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.graphic_eq_rounded,
                      color: Color(0xFF062016),
                      size: 24,
                    ),
                  ),
                ),
                onDestinationSelected: _goToBranch,
                destinations: [
                  for (final destination in _destinations)
                    NavigationRailDestination(
                      icon: Icon(destination.icon),
                      selectedIcon: Icon(destination.selectedIcon),
                      label: Text(destination.label),
                    ),
                ],
              ),
            Expanded(child: navigationShell),
          ],
        ),
        bottomNavigationBar: isWide
            ? null
            : DecoratedBox(
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(
                      color: Theme.of(
                        context,
                      ).colorScheme.outline.withValues(alpha: 0.28),
                    ),
                  ),
                ),
                child: NavigationBar(
                  selectedIndex: navigationShell.currentIndex,
                  onDestinationSelected: _goToBranch,
                  destinations: [
                    for (final destination in _destinations)
                      NavigationDestination(
                        icon: Icon(destination.icon),
                        selectedIcon: Icon(destination.selectedIcon),
                        label: destination.label,
                      ),
                  ],
                ),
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

class _NavigationDestination {
  const _NavigationDestination(this.icon, this.selectedIcon, this.label);

  final IconData icon;
  final IconData selectedIcon;
  final String label;
}
