import 'package:flutter/services.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:material_ui/material_ui.dart';

/// Horizontal scrollable space filter pills (`All Spaces` + every user [Space]).
class SpaceFilterPills extends StatelessWidget {
  const SpaceFilterPills({
    super.key,
    required this.spaces,
    required this.selectedSpaceId,
    required this.onSelectSpace,
  });

  final List<Space> spaces;
  final int? selectedSpaceId;
  final ValueChanged<int?> onSelectSpace;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(
        children: [
          _SpacePill(
            label: 'All Spaces',
            selected: selectedSpaceId == null,
            onTap: () => onSelectSpace(null),
          ),
          for (final space in spaces) ...[
            const SizedBox(width: LeafiaSpacing.gutterSm),
            _SpacePill(
              label: space.name,
              selected: selectedSpaceId == space.id,
              onTap: () => onSelectSpace(space.id),
            ),
          ],
        ],
      ),
    );
  }
}

class _SpacePill extends StatelessWidget {
  const _SpacePill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.leafia;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: LeafiaRadii.borderFull,
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            child: Center(
              widthFactor: 1.0,
              child: AnimatedContainer(
                duration: disableAnimations
                    ? Duration.zero
                    : LeafiaMotion.tapPressDuration,
                curve: LeafiaMotion.tapPressCurve,
                padding: const EdgeInsets.symmetric(
                  horizontal: LeafiaSpacing.gutterLg,
                  vertical: LeafiaSpacing.gutterSm,
                ),
                decoration: BoxDecoration(
                  color: selected ? palette.forestGreen : palette.surfaceCard,
                  borderRadius: LeafiaRadii.borderFull,
                  border: selected
                      ? null
                      : Border.all(color: palette.outlineSubtle),
                  boxShadow: selected ? const [] : palette.pillShadow,
                ),
                child: Text(
                  label,
                  style: LeafiaTypography.labelLg.copyWith(
                    color: selected
                        ? palette.onForestGreen
                        : palette.onSurfaceSubtle,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
