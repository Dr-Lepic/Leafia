import 'package:leafia/app/theme.dart';
import 'package:leafia/core/widgets/hold_to_act_button.dart';
import 'package:leafia/core/widgets/plant_mood_avatar.dart';
import 'package:leafia/core/widgets/tactile_button.dart';
import 'package:leafia/data/db/daos/care_dao.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:leafia/data/seed/plant_encyclopedia.dart';
import 'package:leafia/features/plant_passport/widgets/plant_photo_box.dart';
import 'package:material_ui/material_ui.dart';

/// Priority care task card matching Stitch `today_dashboard/code.html`.
class CareTaskCard extends StatelessWidget {
  const CareTaskCard({
    super.key,
    required this.task,
    required this.onComplete,
    required this.onStillDamp,
    required this.onSnooze,
    this.onTapCard,
  });

  final DueCareTask task;
  final VoidCallback onComplete;
  final VoidCallback onStillDamp;
  final VoidCallback onSnooze;
  final VoidCallback? onTapCard;

  String _formatPotChipText() {
    final plant = task.plant;
    final taskLabel = switch (task.schedule.taskType) {
      CareTaskType.water => 'Water',
      CareTaskType.fertilize =>
        task.fertilizer != null ? 'Fertilize ${task.fertilizer!.name}' : 'Fertilize',
      CareTaskType.rotate => 'Rotate Pot',
      CareTaskType.mist => 'Mist',
      CareTaskType.wipeLeaves => 'Wipe Leaves',
      CareTaskType.repot => 'Repot',
      CareTaskType.treatment => 'Treatment',
    };

    final potName = plant.potMaterial.displayName;
    final size = plant.potSizeInches;
    if (size != null) {
      final sizeStr = size == size.roundToDouble()
          ? size.toInt().toString()
          : size.toStringAsFixed(1);
      return '$taskLabel • $potName $sizeStr in';
    }
    return '$taskLabel • $potName';
  }

  IconData _taskChipIcon() {
    return switch (task.schedule.taskType) {
      CareTaskType.water => Icons.water_drop_rounded,
      CareTaskType.fertilize => Icons.science_rounded,
      CareTaskType.rotate => Icons.rotate_right_rounded,
      CareTaskType.mist => Icons.grain_rounded,
      CareTaskType.wipeLeaves => Icons.cleaning_services_rounded,
      CareTaskType.repot => Icons.yard_rounded,
      CareTaskType.treatment => Icons.healing_rounded,
    };
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.leafia;
    final plant = task.plant;
    final space = task.space;
    final mood = plantMoodFromStatus(plant.status);

    return Container(
      decoration: BoxDecoration(
        color: palette.surfaceCard,
        borderRadius: LeafiaRadii.borderXl,
        border: palette.cardBorder,
        boxShadow: palette.cardShadow,
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: LeafiaRadii.borderXl,
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              button: onTapCard != null,
              label:
                  'Open ${plant.nickname} passport, ${space.name}, ${_formatPotChipText()}',
              child: InkWell(
                onTap: onTapCard,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    LeafiaSpacing.gutterLg,
                    LeafiaSpacing.gutterLg,
                    LeafiaSpacing.gutterLg,
                    LeafiaSpacing.gutterMd,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 64x64 rounded thumbnail + corner PlantMoodAvatar
                      SizedBox(
                        width: 68,
                        height: 68,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Container(
                              width: 64,
                              height: 64,
                              decoration: BoxDecoration(
                                borderRadius: LeafiaRadii.borderMd,
                                border: Border.all(
                                  color: palette.outlineSubtle,
                                ),
                              ),
                              child: ClipRRect(
                                borderRadius: LeafiaRadii.borderMd,
                                child: PlantPhotoBox(
                                  photoPath: plant.coverPhotoPath,
                                  fallbackAssetPath:
                                      PlantEncyclopedia.referencePhotoFor(
                                        speciesName: plant.speciesName,
                                        commonName: plant.nickname,
                                      ),
                                  fallbackIconSize: 30,
                                  cacheWidth:
                                      (64 *
                                              MediaQuery.devicePixelRatioOf(
                                                context,
                                              ))
                                          .round(),
                                ),
                              ),
                            ),
                            PositionedDirectional(
                              end: 0,
                              bottom: 0,
                              child: PlantMoodAvatar(mood: mood, size: 24),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: LeafiaSpacing.gutterMd),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              plant.nickname,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: LeafiaTypography.titleMd.copyWith(
                                color: palette.onSurfaceCard,
                              ),
                            ),
                            const SizedBox(height: LeafiaSpacing.gutterXs),
                            Text(
                              '${space.name} • ${space.lightLevel.displayName}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: LeafiaTypography.bodySm.copyWith(
                                color: palette.textMuted,
                              ),
                            ),
                            const SizedBox(height: LeafiaSpacing.gutterSm),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: LeafiaSpacing.gutterMd,
                                vertical: LeafiaSpacing.gutterXs,
                              ),
                              decoration: BoxDecoration(
                                color: palette.terracottaTint,
                                borderRadius: LeafiaRadii.borderFull,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    _taskChipIcon(),
                                    size: 14,
                                    color: palette.onTerracottaTint,
                                  ),
                                  const SizedBox(width: LeafiaSpacing.gutterXs),
                                  Flexible(
                                    child: Text(
                                      _formatPotChipText(),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: LeafiaTypography.tabular(
                                        LeafiaTypography.labelSm,
                                      ).copyWith(
                                        color: palette.onTerracottaTint,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                LeafiaSpacing.gutterLg,
                0,
                LeafiaSpacing.gutterLg,
                LeafiaSpacing.gutterLg,
              ),
              child: _buildActionFooter(palette),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionFooter(LeafiaPalette palette) {
    final taskType = task.schedule.taskType;
    final Widget primaryButton = switch (taskType) {
      CareTaskType.water => HoldToActButton(
        label: 'Hold to Water',
        completedLabel: 'Watered',
        icon: Icons.water_drop_rounded,
        backgroundColor: palette.waterBlueDeep,
        foregroundColor: palette.onWaterBlueDeep,
        lipColor: palette.waterBlueLip,
        fillColor: palette.waterWaveFill,
        onCompleted: onComplete,
      ),
      CareTaskType.fertilize => HoldToActButton(
        label: 'Hold to Feed',
        completedLabel: 'Fed',
        icon: Icons.science_rounded,
        backgroundColor: palette.forestGreen,
        foregroundColor: palette.onForestGreen,
        lipColor: palette.forestGreenLip,
        fillColor: palette.feedWaveFill,
        onCompleted: onComplete,
      ),
      CareTaskType.rotate => TactileButton(
        label: 'Mark Rotated',
        icon: Icons.rotate_right_rounded,
        backgroundColor: palette.terracottaDeep,
        foregroundColor: palette.onTerracottaDeep,
        lipColor: palette.terracottaLip,
        expand: true,
        onPressed: onComplete,
      ),
      CareTaskType.mist => TactileButton(
        label: 'Mark Misted',
        icon: Icons.grain_rounded,
        backgroundColor: palette.waterBlueDeep,
        foregroundColor: palette.onWaterBlueDeep,
        lipColor: palette.waterBlueLip,
        expand: true,
        onPressed: onComplete,
      ),
      CareTaskType.wipeLeaves => TactileButton(
        label: 'Mark Wiped',
        icon: Icons.cleaning_services_rounded,
        backgroundColor: palette.forestGreen,
        foregroundColor: palette.onForestGreen,
        lipColor: palette.forestGreenLip,
        expand: true,
        onPressed: onComplete,
      ),
      CareTaskType.repot => TactileButton(
        label: 'Mark Repotted',
        icon: Icons.yard_rounded,
        backgroundColor: palette.terracottaDeep,
        foregroundColor: palette.onTerracottaDeep,
        lipColor: palette.terracottaLip,
        expand: true,
        onPressed: onComplete,
      ),
      CareTaskType.treatment => TactileButton(
        label: 'Log Treatment',
        icon: Icons.healing_rounded,
        backgroundColor: palette.terracottaDeep,
        foregroundColor: palette.onTerracottaDeep,
        lipColor: palette.terracottaLip,
        expand: true,
        onPressed: onComplete,
      ),
    };

    final secondaryButton = taskType == CareTaskType.water
        ? Tooltip(
            message:
                'Snooze watering 2 days; suggests a longer interval after 2 damp cycles',
            child: TactileButton.subtle(
              label: 'Still Damp',
              onPressed: onStillDamp,
            ),
          )
        : Tooltip(
            message: 'Snooze this task until tomorrow',
            child: TactileButton.subtle(label: 'Snooze', onPressed: onSnooze),
          );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(child: primaryButton),
        const SizedBox(width: LeafiaSpacing.gutterSm),
        secondaryButton,
      ],
    );
  }
}
