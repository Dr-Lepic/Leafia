import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/core/services/adaptive_watering_scheduler.dart';
import 'package:leafia/data/db/daos/plants_dao.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:leafia/data/providers/database_providers.dart';
import 'package:leafia/data/seed/plant_encyclopedia.dart';
import 'package:leafia/features/plant_passport/widgets/plant_photo_box.dart';
import 'package:material_ui/material_ui.dart';

/// 2-column visual card for a potted houseplant matching Stitch `my_plants/code.html`.
class PlantGridCard extends ConsumerWidget {
  const PlantGridCard({
    super.key,
    required this.summary,
    required this.onTap,
    this.isSelected = false,
  });

  final PlantSummary summary;
  final VoidCallback onTap;
  final bool isSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.leafia;
    final plant = summary.plant;
    final now = ref.watch(todayClockProvider)();
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final cacheWidth = (240 * dpr).round();

    final microLabel =
        '${plant.potMaterial.displayName} • ${summary.soilMix?.name ?? plant.wateringMethod.displayName}';
    final countdown = _resolveWaterCountdown(
      summary: summary,
      now: now,
      palette: palette,
    );

    return Container(
      decoration: BoxDecoration(
        color: palette.surfaceCard,
        borderRadius: LeafiaRadii.borderXl,
        border: isSelected
            ? Border.all(color: palette.forestGreen, width: 2)
            : palette.cardBorder,
        boxShadow: palette.cardShadow,
      ),
      child: ClipRRect(
        borderRadius: LeafiaRadii.borderXl,
        child: Material(
          color: palette.surfaceCard,
          child: InkWell(
            onTap: onTap,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      height: 128,
                      width: double.infinity,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Hero(
                            tag: 'plant-photo-${plant.id}',
                            child: PlantPhotoBox(
                              photoPath: plant.coverPhotoPath,
                              fallbackAssetPath:
                                  PlantEncyclopedia.referencePhotoFor(
                                    speciesName: plant.speciesName,
                                    commonName: plant.nickname,
                                  ),
                              cacheWidth: cacheWidth,
                              fallbackColor: palette.sageTint,
                              fallbackIconColor: palette.forestGreen,
                              fallbackIconSize: 28,
                            ),
                          ),
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 0,
                            height: 48,
                            child: IgnorePointer(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.bottomCenter,
                                    end: Alignment.topCenter,
                                    colors: [
                                      palette.photoScrim.withValues(
                                        alpha: 0.24,
                                      ),
                                      palette.photoScrim.withValues(
                                        alpha: 0.0,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          PositionedDirectional(
                            top: LeafiaSpacing.gutterSm,
                            start: LeafiaSpacing.gutterSm,
                            end: LeafiaSpacing.gutterSm,
                            child: Align(
                              alignment: AlignmentDirectional.topStart,
                              child: _PlantStatusChip(status: plant.status),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        LeafiaSpacing.gutterMd,
                        LeafiaSpacing.gutterMd,
                        LeafiaSpacing.gutterMd,
                        LeafiaSpacing.gutterSm,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            plant.nickname,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: LeafiaTypography.titleMd.copyWith(
                              color: palette.onSurfaceCard,
                            ),
                          ),
                          const SizedBox(height: LeafiaSpacing.gutterXs),
                          Text(
                            microLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: LeafiaTypography.bodySm.copyWith(
                              color: palette.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    LeafiaSpacing.gutterMd,
                    0,
                    LeafiaSpacing.gutterMd,
                    LeafiaSpacing.gutterMd,
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: LeafiaSpacing.gutterSm,
                      vertical: LeafiaSpacing.gutterXs,
                    ),
                    decoration: BoxDecoration(
                      color: countdown.backgroundColor,
                      borderRadius: LeafiaRadii.borderMd,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.water_drop_rounded,
                          size: 14,
                          color: countdown.foregroundColor,
                        ),
                        const SizedBox(width: LeafiaSpacing.gutterXs),
                        Expanded(
                          child: Text(
                            countdown.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: LeafiaTypography.tabular(
                              LeafiaTypography.labelSm,
                            ).copyWith(color: countdown.foregroundColor),
                          ),
                        ),
                      ],
                    ),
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

class _WaterCountdownStyle {
  const _WaterCountdownStyle({
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
  });

  final String label;
  final Color backgroundColor;
  final Color foregroundColor;
}

_WaterCountdownStyle _resolveWaterCountdown({
  required PlantSummary summary,
  required DateTime now,
  required LeafiaPalette palette,
}) {
  final schedule = summary.nextWaterSchedule;
  if (schedule == null) {
    return _WaterCountdownStyle(
      label: 'No schedule',
      backgroundColor: palette.surfaceSubtle,
      foregroundColor: palette.onSurfaceSubtle,
    );
  }

  final today = AdaptiveWateringScheduler.dateOnly(now);
  final due = AdaptiveWateringScheduler.dateOnly(schedule.nextDueAt);
  final daysUntil = due.difference(today).inDays;

  if (daysUntil < 0) {
    return _WaterCountdownStyle(
      label: 'Overdue',
      backgroundColor: palette.terracottaTint,
      foregroundColor: palette.onTerracottaTint,
    );
  }

  if (daysUntil == 0) {
    return _WaterCountdownStyle(
      label: 'Water today',
      backgroundColor: palette.terracottaTint,
      foregroundColor: palette.onTerracottaTint,
    );
  }

  final label = daysUntil == 1 ? 'Water in 1 day' : 'Water in $daysUntil days';
  final mutedStatus =
      summary.plant.status == PlantStatus.quarantined ||
      summary.plant.status == PlantStatus.dormant;

  if (mutedStatus) {
    return _WaterCountdownStyle(
      label: label,
      backgroundColor: palette.surfaceSubtle,
      foregroundColor: palette.onSurfaceSubtle,
    );
  }

  return _WaterCountdownStyle(
    label: label,
    backgroundColor: palette.waterTint,
    foregroundColor: palette.onWaterTint,
  );
}

class _PlantStatusChip extends StatelessWidget {
  const _PlantStatusChip({required this.status});

  final PlantStatus status;

  @override
  Widget build(BuildContext context) {
    final palette = context.leafia;
    final (bg, fg, border) = switch (status) {
      PlantStatus.thriving => (
        palette.sageTint,
        palette.onSageTint,
        null,
      ),
      PlantStatus.thirsty => (
        palette.terracottaTint,
        palette.onTerracottaTint,
        null,
      ),
      PlantStatus.needsAttention => (
        palette.terracottaTint,
        palette.onTerracottaTint,
        null,
      ),
      PlantStatus.quarantined => (
        palette.surfaceCard,
        palette.onSurfaceCard,
        palette.sunAmber,
      ),
      PlantStatus.dormant => (
        palette.surfaceSubtle,
        palette.onSurfaceSubtle,
        palette.outlineSubtle,
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: LeafiaSpacing.gutterSm,
        vertical: LeafiaSpacing.gutterXs,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: LeafiaRadii.borderFull,
        border: border != null ? Border.all(color: border) : null,
      ),
      child: Text(
        status.displayName,
        style: LeafiaTypography.labelSm.copyWith(color: fg),
      ),
    );
  }
}
