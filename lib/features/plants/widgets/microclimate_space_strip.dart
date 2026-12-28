import 'package:flutter/services.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/core/services/light_meter_service.dart';
import 'package:leafia/data/db/daos/spaces_dao.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:material_ui/material_ui.dart';

/// Resolves a contextual icon for a space based on its name and [LightLevel].
IconData iconForSpace(String name, LightLevel lightLevel) {
  final lower = name.toLowerCase();
  if (lower.contains('veranda') ||
      lower.contains('balcony') ||
      lower.contains('patio') ||
      lower.contains('porch')) {
    return Icons.wb_twilight_rounded;
  }
  if (lower.contains('living') ||
      lower.contains('lounge') ||
      lower.contains('sofa')) {
    return Icons.weekend_rounded;
  }
  if (lower.contains('desk') ||
      lower.contains('study') ||
      lower.contains('office')) {
    return Icons.desk_rounded;
  }
  if (lower.contains('bed') || lower.contains('sleep')) {
    return Icons.bed_rounded;
  }
  if (lower.contains('kitchen') || lower.contains('dining')) {
    return Icons.kitchen_rounded;
  }
  if (lower.contains('bath') || lower.contains('shower')) {
    return Icons.water_rounded;
  }
  if (lower.contains('window') || lower.contains('sill')) {
    return Icons.wb_sunny_rounded;
  }

  return switch (lightLevel) {
    LightLevel.low => Icons.nights_stay_rounded,
    LightLevel.mediumIndirect => Icons.wb_cloudy_rounded,
    LightLevel.brightIndirect => Icons.wb_twilight_rounded,
    LightLevel.partialDirect => Icons.wb_sunny_rounded,
  };
}

/// Formats `"{light} • {measuredLux} • {airflow} • {count} plants"` (omitting blank fields).
String formatSpaceSummaryLine(SpaceWithPlantCount item) {
  final parts = <String>[item.space.lightLevel.displayName];
  final lux = item.space.measuredLux;
  if (lux != null) {
    parts.add(LightMeterService.formatLux(lux.toDouble()));
  }
  final airflow = item.space.airflowNote.trim();
  if (airflow.isNotEmpty) {
    parts.add(airflow);
  }
  final countLabel = item.plantCount == 1
      ? '1 plant'
      : '${item.plantCount} plants';
  parts.add(countLabel);
  return parts.join(' • ');
}

/// Horizontal scrollable microclimate space cards + compact Manage Spaces card.
class MicroclimateSpaceStrip extends StatelessWidget {
  const MicroclimateSpaceStrip({
    super.key,
    required this.spaces,
    required this.selectedSpaceId,
    required this.onToggleSpace,
    required this.onManageSpaces,
  });

  final List<SpaceWithPlantCount> spaces;
  final int? selectedSpaceId;
  final ValueChanged<int> onToggleSpace;
  final VoidCallback onManageSpaces;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final item in spaces) ...[
              _MicroclimateSpaceCard(
                item: item,
                selected: selectedSpaceId == item.space.id,
                onTap: () => onToggleSpace(item.space.id),
              ),
              const SizedBox(width: LeafiaSpacing.gutterSm),
            ],
            _ManageSpacesCard(onTap: onManageSpaces),
          ],
        ),
      ),
    );
  }
}

class _MicroclimateSpaceCard extends StatelessWidget {
  const _MicroclimateSpaceCard({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final SpaceWithPlantCount item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.leafia;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final space = item.space;
    final subtitle = formatSpaceSummaryLine(item);

    return Semantics(
      button: true,
      selected: selected,
      label: '${space.name}, $subtitle',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: LeafiaRadii.borderLg,
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: AnimatedContainer(
            duration: disableAnimations
                ? Duration.zero
                : LeafiaMotion.tapPressDuration,
            curve: LeafiaMotion.tapPressCurve,
            width: 204,
            padding: const EdgeInsets.all(LeafiaSpacing.gutterMd),
            decoration: BoxDecoration(
              color: selected ? palette.sageTint : palette.surfaceCard,
              borderRadius: LeafiaRadii.borderLg,
              border: Border.all(
                color: selected ? palette.forestGreen : palette.outlineSubtle,
                width: selected ? 1.5 : 1.0,
              ),
              boxShadow: palette.cardShadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        space.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: LeafiaTypography.titleMd.copyWith(
                          color: selected
                              ? palette.onSageTint
                              : palette.onSurfaceCard,
                        ),
                      ),
                    ),
                    const SizedBox(width: LeafiaSpacing.gutterSm),
                    Icon(
                      iconForSpace(space.name, space.lightLevel),
                      size: 18,
                      color: palette.forestGreen,
                    ),
                  ],
                ),
                const SizedBox(height: LeafiaSpacing.gutterXs),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: LeafiaTypography.tabular(LeafiaTypography.bodySm)
                      .copyWith(
                        color: selected
                            ? palette.onSageTint
                            : palette.textMuted,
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

class _ManageSpacesCard extends StatelessWidget {
  const _ManageSpacesCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.leafia;
    return Semantics(
      button: true,
      label: 'Manage Spaces',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: LeafiaRadii.borderLg,
          onTap: () {
            HapticFeedback.lightImpact();
            onTap();
          },
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: LeafiaSpacing.gutterLg,
              vertical: LeafiaSpacing.gutterMd,
            ),
            decoration: BoxDecoration(
              color: palette.surfaceCard,
              borderRadius: LeafiaRadii.borderLg,
              border: Border.all(color: palette.sageBorder),
              boxShadow: palette.pillShadow,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.tune_rounded,
                  size: 20,
                  color: palette.forestGreen,
                ),
                const SizedBox(height: LeafiaSpacing.gutterXs),
                Text(
                  'Manage Spaces',
                  style: LeafiaTypography.labelSm.copyWith(
                    color: palette.onSurfaceCard,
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
