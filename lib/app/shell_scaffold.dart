import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:leafia/app/theme.dart';
import 'package:material_ui/material_ui.dart';

class _NavTabItem {
  const _NavTabItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
}

/// Persistent 4-tab shell scaffold matching the Stitch floating bottom nav bar.
class LeafiaShellScaffold extends StatelessWidget {
  const LeafiaShellScaffold({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static const List<_NavTabItem> _tabs = [
    _NavTabItem(
      label: 'Today',
      icon: Icons.wb_sunny_outlined,
      activeIcon: Icons.wb_sunny,
    ),
    _NavTabItem(
      label: 'My Plants',
      icon: Icons.local_florist_outlined,
      activeIcon: Icons.local_florist,
    ),
    _NavTabItem(
      label: 'Propagate',
      icon: Icons.content_cut_outlined,
      activeIcon: Icons.content_cut,
    ),
    _NavTabItem(
      label: 'Recipes',
      icon: Icons.science_outlined,
      activeIcon: Icons.science,
    ),
  ];

  void _onTapTab(int index) {
    HapticFeedback.selectionClick();
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentIndex = navigationShell.currentIndex;
    final isWide = MediaQuery.sizeOf(context).width >= 600;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    if (isWide) {
      return Scaffold(
        backgroundColor: LeafiaColors.creamCanvas,
        body: SafeArea(
          bottom: false,
          child: Row(
            children: [
              NavigationRail(
                backgroundColor: LeafiaColors.surfaceCard,
                selectedIndex: currentIndex,
                onDestinationSelected: _onTapTab,
                labelType: NavigationRailLabelType.all,
                indicatorColor: LeafiaColors.sageTint,
                selectedIconTheme: const IconThemeData(
                  color: LeafiaColors.forestGreen,
                  size: 22,
                ),
                unselectedIconTheme: const IconThemeData(
                  color: LeafiaColors.textMuted,
                  size: 22,
                ),
                selectedLabelTextStyle: LeafiaTypography.labelSm.copyWith(
                  color: LeafiaColors.forestGreen,
                ),
                unselectedLabelTextStyle: LeafiaTypography.labelSm.copyWith(
                  color: LeafiaColors.textMuted,
                ),
                destinations: [
                  for (final tab in _tabs)
                    NavigationRailDestination(
                      icon: Icon(tab.icon),
                      selectedIcon: Icon(tab.activeIcon),
                      label: Text(tab.label),
                    ),
                ],
              ),
              const VerticalDivider(
                width: 1,
                thickness: 1,
                color: LeafiaColors.outlineSubtle,
              ),
              Expanded(child: navigationShell),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: LeafiaColors.creamCanvas,
      body: navigationShell,
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            LeafiaSpacing.pageMargin,
            LeafiaSpacing.gutterXs,
            LeafiaSpacing.pageMargin,
            LeafiaSpacing.gutterMd,
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: LeafiaColors.surfaceCard,
              borderRadius: LeafiaRadii.borderXl,
              border: Border.all(color: LeafiaColors.outlineSubtle),
              boxShadow: LeafiaShadows.navBar,
            ),
            child: Padding(
              padding: const EdgeInsets.all(LeafiaSpacing.gutterSm),
              child: Row(
                children: List.generate(_tabs.length, (index) {
                  final tab = _tabs[index];
                  final isActive = index == currentIndex;
                  return Expanded(
                    child: Semantics(
                      button: true,
                      selected: isActive,
                      label: tab.label,
                      child: InkWell(
                        borderRadius: LeafiaRadii.borderLg,
                        onTap: () => _onTapTab(index),
                        child: AnimatedContainer(
                          duration: disableAnimations
                              ? Duration.zero
                              : LeafiaMotion.tapPressDuration,
                          curve: LeafiaMotion.tapPressCurve,
                          constraints: const BoxConstraints(
                            minWidth: 48,
                            minHeight: 48,
                          ),
                          padding: const EdgeInsets.symmetric(
                            vertical: LeafiaSpacing.gutterXs,
                          ),
                          decoration: BoxDecoration(
                            color: isActive
                                ? LeafiaColors.sageTint
                                : Colors.transparent,
                            borderRadius: LeafiaRadii.borderLg,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                isActive ? tab.activeIcon : tab.icon,
                                size: 22,
                                color: isActive
                                    ? LeafiaColors.forestGreen
                                    : LeafiaColors.textMuted,
                              ),
                              const SizedBox(height: LeafiaSpacing.gutterXs),
                              Text(
                                tab.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: LeafiaTypography.labelSm.copyWith(
                                  color: isActive
                                      ? LeafiaColors.forestGreen
                                      : LeafiaColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
