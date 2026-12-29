import 'package:flutter/services.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/core/services/adaptive_watering_scheduler.dart';
import 'package:leafia/core/widgets/tactile_button.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:leafia/data/seed/plant_encyclopedia.dart';
import 'package:leafia/features/plant_passport/widgets/plant_photo_box.dart';
import 'package:material_ui/material_ui.dart';

/// Returns the tabular elapsed day count (`>= 1`) since [startedAt] as of [now].
int propagationElapsedDays(DateTime startedAt, DateTime now) {
  final today = AdaptiveWateringScheduler.dateOnly(now);
  final start = AdaptiveWateringScheduler.dateOnly(startedAt);
  final diff = today.difference(start).inDays;
  return diff < 1 ? 1 : diff;
}

/// Returns `true` when a water cutting is due or overdue for a water refresh.
bool isPropagationWaterRefreshDue(Propagation cutting, DateTime now) {
  if (cutting.medium != PropagationMedium.water ||
      cutting.stage == PropagationStage.potted) {
    return false;
  }
  final nextRefresh = cutting.nextWaterRefreshAt;
  if (nextRefresh == null) return true;
  final today = AdaptiveWateringScheduler.dateOnly(now);
  return !AdaptiveWateringScheduler.dateOnly(nextRefresh).isAfter(today);
}

/// Elevated botanical card displaying a single propagation cutting, its 4-step
/// lifecycle progress stepper, notes, water refresh status, and graduation CTA.
class CuttingCard extends StatelessWidget {
  const CuttingCard({
    super.key,
    required this.cutting,
    required this.now,
    required this.onEdit,
    required this.onSelectStage,
    required this.onRefreshWater,
    required this.onGraduate,
  });

  final Propagation cutting;
  final DateTime now;
  final VoidCallback onEdit;
  final ValueChanged<PropagationStage> onSelectStage;
  final VoidCallback onRefreshWater;
  final VoidCallback onGraduate;

  @override
  Widget build(BuildContext context) {
    final days = propagationElapsedDays(cutting.startedAt, now);
    final mediumStyle = _mediumVisualStyle(cutting.medium, context.leafia);
    final isWater = cutting.medium == PropagationMedium.water;
    final isPotted = cutting.stage == PropagationStage.potted;
    final isRooted = cutting.stage == PropagationStage.rooted;
    final waterDue = isPropagationWaterRefreshDue(cutting, now);
    final trimmedSpecies = cutting.speciesName?.trim();
    final trimmedContainer = cutting.containerNote?.trim();
    final trimmedNotes = cutting.notes?.trim();

    final mediumLabel =
        trimmedContainer != null && trimmedContainer.isNotEmpty
            ? '$trimmedContainer • ${cutting.medium.displayName}'
            : cutting.medium.displayName;

    int? daysUntilRefresh;
    if (isWater && !isPotted && !waterDue && cutting.nextWaterRefreshAt != null) {
      final today = AdaptiveWateringScheduler.dateOnly(now);
      daysUntilRefresh = AdaptiveWateringScheduler.dateOnly(
        cutting.nextWaterRefreshAt!,
      ).difference(today).inDays;
    }

    return Container(
      decoration: BoxDecoration(
        color: context.leafia.surfaceCard,
        borderRadius: LeafiaRadii.borderXl,
        border: Border.all(color: context.leafia.sageBorder),
        boxShadow: context.leafia.cardShadow,
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: LeafiaRadii.borderXl,
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(LeafiaSpacing.gutterLg),
          child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _CuttingThumbnail(
                  photoPath: cutting.photoPath,
                  fallbackAssetPath: PlantEncyclopedia.referencePhotoFor(
                    speciesName: cutting.speciesName,
                    commonName: cutting.name,
                  ),
                  style: mediumStyle,
                ),
                const SizedBox(width: LeafiaSpacing.gutterMd),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        cutting.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: LeafiaTypography.titleMd,
                      ),
                      if (trimmedSpecies != null && trimmedSpecies.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          trimmedSpecies,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: LeafiaTypography.speciesItalic.copyWith(
                            fontSize: 12,
                            color: context.leafia.textMuted,
                          ),
                        ),
                      ],
                      const SizedBox(height: LeafiaSpacing.gutterSm),
                      Wrap(
                        spacing: LeafiaSpacing.gutterXs,
                        runSpacing: LeafiaSpacing.gutterXs,
                        children: [
                          _InfoPill(
                            icon: Icons.schedule_rounded,
                            label: 'Day $days',
                            backgroundColor: context.leafia.surfaceSubtle,
                            foregroundColor: context.leafia.onSurfaceSubtle,
                            tabular: true,
                          ),
                          _InfoPill(
                            icon: mediumStyle.icon,
                            label: mediumLabel,
                            backgroundColor: mediumStyle.background,
                            foregroundColor: mediumStyle.foreground,
                          ),
                          if (isRooted)
                            _InfoPill(
                              icon: Icons.eco_rounded,
                              label: 'Ready to Pot',
                              backgroundColor: context.leafia.successLeaf
                                  .withValues(alpha: 0.14),
                              foregroundColor: context.leafia.successLeaf,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: LeafiaSpacing.gutterXs),
                IconButton(
                  key: ValueKey('edit-cutting-${cutting.id}'),
                  tooltip: 'Edit ${cutting.name}',
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  onPressed: onEdit,
                  icon: Icon(
                    Icons.edit_outlined,
                    size: 20,
                    color: context.leafia.textMuted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: LeafiaSpacing.gutterLg),
            _PropagationStepper(
              cuttingId: cutting.id,
              cuttingName: cutting.name,
              currentStage: cutting.stage,
              onSelectStage: (stage) {
                HapticFeedback.selectionClick();
                if (stage == cutting.stage) return;
                if (stage == PropagationStage.potted && !isPotted) {
                  onGraduate();
                } else {
                  onSelectStage(stage);
                }
              },
            ),
            if (trimmedNotes != null && trimmedNotes.isNotEmpty) ...[
              const SizedBox(height: LeafiaSpacing.gutterMd),
              Container(
                padding: const EdgeInsets.all(LeafiaSpacing.gutterMd),
                decoration: BoxDecoration(
                  color: context.leafia.surfaceSubtle,
                  borderRadius: LeafiaRadii.borderMd,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: EdgeInsets.only(top: 1),
                      child: Icon(
                        Icons.sticky_note_2_outlined,
                        size: 16,
                        color: context.leafia.textMuted,
                      ),
                    ),
                    const SizedBox(width: LeafiaSpacing.gutterSm),
                    Expanded(
                      child: Text(
                        trimmedNotes,
                        style: LeafiaTypography.bodySm.copyWith(
                          color: context.leafia.onSurfaceSubtle,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (!isPotted && isWater) ...[
              const SizedBox(height: LeafiaSpacing.gutterMd),
              if (waterDue)
                TactileButton(
                  key: ValueKey('refresh-water-${cutting.id}'),
                  label: 'Refresh Water (Due)',
                  icon: Icons.water_drop_rounded,
                  backgroundColor: context.leafia.waterBlueDeep,
                  foregroundColor: context.leafia.onWaterBlueDeep,
                  lipColor: context.leafia.waterBlueLip,
                  expand: true,
                  onPressed: onRefreshWater,
                )
              else if (daysUntilRefresh != null)
                _WaterCountdownRow(
                  cuttingId: cutting.id,
                  daysUntilRefresh: daysUntilRefresh,
                  onRefreshNow: onRefreshWater,
                ),
            ],
            if (isRooted) ...[
              const SizedBox(height: LeafiaSpacing.gutterSm),
              TactileButton(
                key: ValueKey('graduate-cutting-${cutting.id}'),
                label: 'Move to My Plants',
                icon: Icons.local_florist_rounded,
                backgroundColor: context.leafia.forestGreen,
                foregroundColor: context.leafia.onForestGreen,
                lipColor: context.leafia.forestGreenLip,
                expand: true,
                onPressed: onGraduate,
              ),
            ],
          ],
        ),
        ),
      ),
    );
  }
}

class _CuttingThumbnail extends StatelessWidget {
  const _CuttingThumbnail({
    required this.photoPath,
    required this.style,
    this.fallbackAssetPath,
  });

  final String? photoPath;
  final String? fallbackAssetPath;
  final _MediumVisualStyle style;

  @override
  Widget build(BuildContext context) {
    final hasPhoto = photoPath != null && photoPath!.trim().isNotEmpty;
    final hasFallbackAsset =
        fallbackAssetPath != null && fallbackAssetPath!.trim().isNotEmpty;
    return ClipRRect(
      borderRadius: LeafiaRadii.borderMd,
      child: SizedBox(
        width: 64,
        height: 64,
        child: (hasPhoto || hasFallbackAsset)
            ? PlantPhotoBox(
                photoPath: photoPath,
                fallbackAssetPath: fallbackAssetPath,
                cacheWidth: 192,
                fallbackColor: style.background,
                fallbackIconColor: style.foreground,
                fallbackIconSize: 28,
              )
            : Container(
                color: style.background,
                alignment: Alignment.center,
                child: Icon(
                  style.icon,
                  size: 28,
                  color: style.foreground,
                ),
              ),
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  const _InfoPill({
    required this.icon,
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
    this.tabular = false,
  });

  final IconData icon;
  final String label;
  final Color backgroundColor;
  final Color foregroundColor;
  final bool tabular;

  @override
  Widget build(BuildContext context) {
    final baseStyle = LeafiaTypography.labelSm.copyWith(color: foregroundColor);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: LeafiaSpacing.gutterSm,
        vertical: LeafiaSpacing.gutterXs,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: LeafiaRadii.borderFull,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: foregroundColor),
          const SizedBox(width: LeafiaSpacing.gutterXs),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: tabular ? LeafiaTypography.tabular(baseStyle) : baseStyle,
            ),
          ),
        ],
      ),
    );
  }
}

class _PropagationStepper extends StatelessWidget {
  const _PropagationStepper({
    required this.cuttingId,
    required this.cuttingName,
    required this.currentStage,
    required this.onSelectStage,
  });

  final int cuttingId;
  final String cuttingName;
  final PropagationStage currentStage;
  final ValueChanged<PropagationStage> onSelectStage;

  static const _stages = PropagationStage.values;

  IconData _iconForStage(PropagationStage stage) {
    return switch (stage) {
      PropagationStage.cutting => Icons.content_cut_rounded,
      PropagationStage.rooting => Icons.spa_outlined,
      PropagationStage.rooted => Icons.eco_rounded,
      PropagationStage.potted => Icons.yard_rounded,
    };
  }

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final duration = disableAnimations
        ? Duration.zero
        : LeafiaMotion.tapPressDuration;
    final currentIndex = _stages.indexOf(currentStage);

    return LayoutBuilder(
      builder: (context, constraints) {
        return Stack(
          alignment: Alignment.topCenter,
          children: [
            Positioned(
              top: 18.5,
              left: constraints.maxWidth / (_stages.length * 2),
              right: constraints.maxWidth / (_stages.length * 2),
              child: Row(
                children: List.generate(_stages.length - 1, (segmentIndex) {
                  final isReached = segmentIndex < currentIndex;
                  return Expanded(
                    child: AnimatedContainer(
                      duration: duration,
                      curve: LeafiaMotion.tapPressCurve,
                      height: 3,
                      decoration: BoxDecoration(
                        color: isReached
                            ? context.leafia.forestGreen
                            : context.leafia.outlineSubtle,
                        borderRadius: LeafiaRadii.borderFull,
                      ),
                    ),
                  );
                }),
              ),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: List.generate(_stages.length, (index) {
                final stage = _stages[index];
                final isCompleted = index < currentIndex;
                final isCurrent = index == currentIndex;
                final isHighlighted = isCompleted || isCurrent;
                final activeColor =
                    (stage == PropagationStage.rooted ||
                        stage == PropagationStage.potted) &&
                    isCurrent
                    ? context.leafia.successLeaf
                    : context.leafia.forestGreen;

                return Expanded(
                  child: Semantics(
                    button: true,
                    selected: isCurrent,
                    label: '${stage.displayName} stage for $cuttingName',
                    child: InkWell(
                      key: ValueKey('cutting-$cuttingId-stage-${stage.name}'),
                      borderRadius: LeafiaRadii.borderMd,
                      onTap: () => onSelectStage(stage),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          minWidth: 48,
                          minHeight: 56,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 2,
                            vertical: LeafiaSpacing.gutterXs,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AnimatedContainer(
                                duration: duration,
                                curve: LeafiaMotion.tapPressCurve,
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: isHighlighted
                                      ? activeColor
                                      : context.leafia.surfaceCard,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: isHighlighted
                                        ? activeColor
                                        : context.leafia.sageBorder,
                                    width: isCurrent ? 2 : 1.5,
                                  ),
                                  boxShadow: isCurrent
                                      ? [
                                          BoxShadow(
                                            color: context.leafia.sageTint,
                                            spreadRadius: 3,
                                            blurRadius: 0,
                                          ),
                                        ]
                                      : const [],
                                ),
                                child: Icon(
                                  isCompleted
                                      ? Icons.check_rounded
                                      : _iconForStage(stage),
                                  size: 16,
                                  color: isHighlighted
                                      ? context.leafia.onForestGreen
                                      : context.leafia.textMuted,
                                ),
                              ),
                              const SizedBox(height: LeafiaSpacing.gutterXs),
                              Text(
                                stage.displayName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: LeafiaTypography.labelSm.copyWith(
                                  fontWeight: isCurrent
                                      ? FontWeight.w700
                                      : FontWeight.w600,
                                  color: isHighlighted
                                      ? activeColor
                                      : context.leafia.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ],
        );
      },
    );
  }
}

class _WaterCountdownRow extends StatelessWidget {
  const _WaterCountdownRow({
    required this.cuttingId,
    required this.daysUntilRefresh,
    required this.onRefreshNow,
  });

  final int cuttingId;
  final int daysUntilRefresh;
  final VoidCallback onRefreshNow;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: LeafiaSpacing.gutterMd,
        vertical: LeafiaSpacing.gutterXs,
      ),
      decoration: BoxDecoration(
        color: context.leafia.waterTint,
        borderRadius: LeafiaRadii.borderMd,
      ),
      child: Row(
        children: [
          Icon(
            Icons.water_drop_outlined,
            size: 18,
            color: context.leafia.waterBlueDeep,
          ),
          const SizedBox(width: LeafiaSpacing.gutterSm),
          Expanded(
            child: Text(
              'Refresh in ${daysUntilRefresh}d',
              key: ValueKey('water-countdown-$cuttingId'),
              style: LeafiaTypography.tabular(
                LeafiaTypography.labelSm,
              ).copyWith(color: context.leafia.onWaterTint),
            ),
          ),
          TextButton(
            key: ValueKey('refresh-water-early-$cuttingId'),
            onPressed: onRefreshNow,
            style: TextButton.styleFrom(
              foregroundColor: context.leafia.waterBlueDeep,
              minimumSize: const Size(48, 48),
              padding: const EdgeInsets.symmetric(
                horizontal: LeafiaSpacing.gutterSm,
              ),
            ),
            child: Text(
              'Refresh',
              style: LeafiaTypography.labelSm.copyWith(
                color: context.leafia.waterBlueDeep,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MediumVisualStyle {
  const _MediumVisualStyle({
    required this.background,
    required this.foreground,
    required this.icon,
  });

  final Color background;
  final Color foreground;
  final IconData icon;
}

_MediumVisualStyle _mediumVisualStyle(
  PropagationMedium medium,
  LeafiaPalette palette,
) {
  return switch (medium) {
    PropagationMedium.water => _MediumVisualStyle(
      background: palette.waterTint,
      foreground: palette.onWaterTint,
      icon: Icons.water_drop_rounded,
    ),
    PropagationMedium.sphagnumMoss => _MediumVisualStyle(
      background: palette.sageTint,
      foreground: palette.onSageTint,
      icon: Icons.eco_rounded,
    ),
    PropagationMedium.perlite => _MediumVisualStyle(
      background: palette.surfaceSubtle,
      foreground: palette.onSurfaceSubtle,
      icon: Icons.grain_rounded,
    ),
    PropagationMedium.cocoPeat => _MediumVisualStyle(
      background: palette.terracottaTint,
      foreground: palette.onTerracottaTint,
      icon: Icons.grass_rounded,
    ),
    PropagationMedium.soil => _MediumVisualStyle(
      background: palette.terracottaTint,
      foreground: palette.onTerracottaTint,
      icon: Icons.yard_rounded,
    ),
  };
}
