import 'dart:io';

import 'package:leafia/app/theme.dart';
import 'package:leafia/core/widgets/hold_to_act_button.dart';
import 'package:leafia/core/widgets/plant_mood_avatar.dart';
import 'package:leafia/core/widgets/tactile_button.dart';
import 'package:leafia/data/db/daos/care_dao.dart';
import 'package:leafia/data/db/enums.dart';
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
    final plant = task.plant;
    final space = task.space;
    final mood = plantMoodFromStatus(plant.status);

    return GestureDetector(
      onTap: onTapCard,
      child: Container(
        padding: const EdgeInsets.all(LeafiaSpacing.gutterLg),
        decoration: BoxDecoration(
          color: LeafiaColors.surfaceCard,
          borderRadius: LeafiaRadii.borderXl,
          boxShadow: LeafiaShadows.card,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 64x64 rounded thumbnail + corner PlantMoodAvatar
                SizedBox(
                  width: 68,
                  height: 68,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      _PlantThumbnail(photoPath: plant.coverPhotoPath),
                      Positioned(
                        right: 0,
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
                        style: LeafiaTypography.titleMd,
                      ),
                      const SizedBox(height: LeafiaSpacing.gutterXs),
                      Text(
                        '${space.name} • ${space.lightLevel.displayName}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: LeafiaTypography.bodySm,
                      ),
                      const SizedBox(height: LeafiaSpacing.gutterSm),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: LeafiaSpacing.gutterMd,
                          vertical: LeafiaSpacing.gutterXs,
                        ),
                        decoration: BoxDecoration(
                          color: LeafiaColors.terracottaTint,
                          borderRadius: LeafiaRadii.borderFull,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _taskChipIcon(),
                              size: 14,
                              color: LeafiaColors.onTerracottaTint,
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
                                  color: LeafiaColors.onTerracottaTint,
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
            const SizedBox(height: LeafiaSpacing.gutterMd),
            _buildActionFooter(),
          ],
        ),
      ),
    );
  }

  Widget _buildActionFooter() {
    final taskType = task.schedule.taskType;
    final Widget primaryButton = switch (taskType) {
      CareTaskType.water => HoldToActButton(
        label: 'Hold to Water',
        completedLabel: 'Watered',
        icon: Icons.water_drop_rounded,
        backgroundColor: LeafiaColors.waterBlueDeep,
        foregroundColor: LeafiaColors.onWaterBlueDeep,
        lipColor: LeafiaColors.waterBlueLip,
        fillColor: LeafiaColors.waterTint.withValues(alpha: 0.35),
        onCompleted: onComplete,
      ),
      CareTaskType.fertilize => HoldToActButton(
        label: 'Hold to Feed',
        completedLabel: 'Fed',
        icon: Icons.science_rounded,
        backgroundColor: LeafiaColors.forestGreen,
        foregroundColor: LeafiaColors.onForestGreen,
        lipColor: LeafiaColors.forestGreenLip,
        fillColor: LeafiaColors.sageTint.withValues(alpha: 0.28),
        onCompleted: onComplete,
      ),
      CareTaskType.rotate => TactileButton(
        label: 'Mark Rotated',
        icon: Icons.rotate_right_rounded,
        backgroundColor: LeafiaColors.terracottaDeep,
        foregroundColor: LeafiaColors.onTerracottaDeep,
        lipColor: LeafiaColors.terracottaLip,
        expand: true,
        onPressed: onComplete,
      ),
      CareTaskType.mist => TactileButton(
        label: 'Mark Misted',
        icon: Icons.grain_rounded,
        backgroundColor: LeafiaColors.waterBlueDeep,
        foregroundColor: LeafiaColors.onWaterBlueDeep,
        lipColor: LeafiaColors.waterBlueLip,
        expand: true,
        onPressed: onComplete,
      ),
      CareTaskType.wipeLeaves => TactileButton(
        label: 'Mark Wiped',
        icon: Icons.cleaning_services_rounded,
        backgroundColor: LeafiaColors.forestGreen,
        foregroundColor: LeafiaColors.onForestGreen,
        lipColor: LeafiaColors.forestGreenLip,
        expand: true,
        onPressed: onComplete,
      ),
      CareTaskType.repot => TactileButton(
        label: 'Mark Repotted',
        icon: Icons.yard_rounded,
        backgroundColor: LeafiaColors.terracottaDeep,
        foregroundColor: LeafiaColors.onTerracottaDeep,
        lipColor: LeafiaColors.terracottaLip,
        expand: true,
        onPressed: onComplete,
      ),
      CareTaskType.treatment => TactileButton(
        label: 'Log Treatment',
        icon: Icons.healing_rounded,
        backgroundColor: LeafiaColors.terracottaDeep,
        foregroundColor: LeafiaColors.onTerracottaDeep,
        lipColor: LeafiaColors.terracottaLip,
        expand: true,
        onPressed: onComplete,
      ),
    };

    final secondaryButton = taskType == CareTaskType.water
        ? TactileButton.subtle(label: 'Still Damp', onPressed: onStillDamp)
        : TactileButton.subtle(label: 'Snooze', onPressed: onSnooze);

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

class _PlantThumbnail extends StatelessWidget {
  const _PlantThumbnail({this.photoPath});

  final String? photoPath;

  @override
  Widget build(BuildContext context) {
    final path = photoPath;
    if (path != null && path.isNotEmpty) {
      final file = File(path);
      if (file.existsSync()) {
        return ClipRRect(
          borderRadius: LeafiaRadii.borderMd,
          child: Image.file(
            file,
            width: 64,
            height: 64,
            fit: BoxFit.cover,
          ),
        );
      }
    }

    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        color: LeafiaColors.sageTint,
        borderRadius: LeafiaRadii.borderMd,
        border: Border.all(color: LeafiaColors.outlineSubtle),
      ),
      child: const Icon(
        Icons.local_florist_rounded,
        size: 30,
        color: LeafiaColors.forestGreen,
      ),
    );
  }
}
