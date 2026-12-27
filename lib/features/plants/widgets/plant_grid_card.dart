import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/core/services/adaptive_watering_scheduler.dart';
import 'package:leafia/core/services/photo_storage_service.dart';
import 'package:leafia/data/db/daos/plants_dao.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:leafia/data/providers/database_providers.dart';
import 'package:material_ui/material_ui.dart';

/// 2-column visual card for a potted houseplant matching Stitch `my_plants/code.html`.
class PlantGridCard extends ConsumerWidget {
  const PlantGridCard({
    super.key,
    required this.summary,
    required this.onTap,
  });

  final PlantSummary summary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plant = summary.plant;
    final now = ref.watch(todayClockProvider)();
    final photoService = ref.watch(photoStorageServiceProvider);

    final microLabel =
        '${plant.potMaterial.displayName} • ${summary.soilMix?.name ?? plant.wateringMethod.displayName}';
    final countdown = _resolveWaterCountdown(
      summary: summary,
      now: now,
    );

    return Container(
      decoration: BoxDecoration(
        color: LeafiaColors.surfaceCard,
        borderRadius: LeafiaRadii.borderXl,
        boxShadow: LeafiaShadows.card,
      ),
      child: ClipRRect(
        borderRadius: LeafiaRadii.borderXl,
        child: Material(
          color: LeafiaColors.surfaceCard,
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
                            child: _PlantCoverImage(
                              photoPath: plant.coverPhotoPath,
                              photoService: photoService,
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
                                      LeafiaColors.onCreamCanvas.withValues(
                                        alpha: 0.22,
                                      ),
                                      LeafiaColors.onCreamCanvas.withValues(
                                        alpha: 0.0,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            top: LeafiaSpacing.gutterSm,
                            left: LeafiaSpacing.gutterSm,
                            child: _PlantStatusChip(status: plant.status),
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
                            style: LeafiaTypography.titleMd,
                          ),
                          const SizedBox(height: LeafiaSpacing.gutterXs),
                          Text(
                            microLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: LeafiaTypography.bodySm,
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
}) {
  final schedule = summary.nextWaterSchedule;
  if (schedule == null) {
    return const _WaterCountdownStyle(
      label: 'No schedule',
      backgroundColor: LeafiaColors.surfaceSubtle,
      foregroundColor: LeafiaColors.onSurfaceSubtle,
    );
  }

  final today = AdaptiveWateringScheduler.dateOnly(now);
  final due = AdaptiveWateringScheduler.dateOnly(schedule.nextDueAt);
  final daysUntil = due.difference(today).inDays;

  if (daysUntil < 0) {
    return const _WaterCountdownStyle(
      label: 'Overdue',
      backgroundColor: LeafiaColors.terracottaTint,
      foregroundColor: LeafiaColors.onTerracottaTint,
    );
  }

  if (daysUntil == 0) {
    return const _WaterCountdownStyle(
      label: 'Water today',
      backgroundColor: LeafiaColors.terracottaTint,
      foregroundColor: LeafiaColors.onTerracottaTint,
    );
  }

  final label = daysUntil == 1 ? 'Water in 1 day' : 'Water in $daysUntil days';
  final mutedStatus =
      summary.plant.status == PlantStatus.quarantined ||
      summary.plant.status == PlantStatus.dormant;

  if (mutedStatus) {
    return _WaterCountdownStyle(
      label: label,
      backgroundColor: LeafiaColors.surfaceSubtle,
      foregroundColor: LeafiaColors.onSurfaceSubtle,
    );
  }

  return _WaterCountdownStyle(
    label: label,
    backgroundColor: LeafiaColors.waterTint,
    foregroundColor: LeafiaColors.onWaterTint,
  );
}

class _PlantStatusChip extends StatelessWidget {
  const _PlantStatusChip({required this.status});

  final PlantStatus status;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, border) = switch (status) {
      PlantStatus.thriving => (
        LeafiaColors.sageTint,
        LeafiaColors.onSageTint,
        null,
      ),
      PlantStatus.thirsty => (
        LeafiaColors.terracottaTint,
        LeafiaColors.onTerracottaTint,
        null,
      ),
      PlantStatus.needsAttention => (
        LeafiaColors.terracottaTint,
        LeafiaColors.onTerracottaTint,
        null,
      ),
      PlantStatus.quarantined => (
        LeafiaColors.surfaceCard,
        LeafiaColors.onSurfaceCard,
        LeafiaColors.sunAmber,
      ),
      PlantStatus.dormant => (
        LeafiaColors.surfaceSubtle,
        LeafiaColors.onSurfaceSubtle,
        LeafiaColors.outlineSubtle,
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

class _PlantCoverImage extends StatefulWidget {
  const _PlantCoverImage({
    required this.photoPath,
    required this.photoService,
  });

  final String? photoPath;
  final PhotoStorageService photoService;

  @override
  State<_PlantCoverImage> createState() => _PlantCoverImageState();
}

class _PlantCoverImageState extends State<_PlantCoverImage> {
  Future<File?>? _resolvedFileFuture;

  @override
  void initState() {
    super.initState();
    _resolve();
  }

  @override
  void didUpdateWidget(covariant _PlantCoverImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.photoPath != widget.photoPath ||
        oldWidget.photoService != widget.photoService) {
      _resolve();
    }
  }

  void _resolve() {
    final path = widget.photoPath;
    if (path == null || path.trim().isEmpty) {
      _resolvedFileFuture = null;
      return;
    }
    _resolvedFileFuture = widget.photoService.resolveFile(path).then((file) {
      return file.existsSync() ? file : null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final future = _resolvedFileFuture;
    if (future == null) {
      return const _BotanicalPhotoFallback();
    }

    return FutureBuilder<File?>(
      future: future,
      builder: (context, snapshot) {
        final file = snapshot.data;
        if (file != null) {
          return Image.file(
            file,
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
            errorBuilder: (_, _, _) => const _BotanicalPhotoFallback(),
          );
        }
        return const _BotanicalPhotoFallback();
      },
    );
  }
}

class _BotanicalPhotoFallback extends StatelessWidget {
  const _BotanicalPhotoFallback();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            LeafiaColors.sageTint,
            LeafiaColors.creamCanvas,
          ],
        ),
      ),
      child: Center(
        child: Container(
          width: 48,
          height: 48,
          decoration: const BoxDecoration(
            color: LeafiaColors.surfaceCard,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.local_florist_rounded,
            size: 26,
            color: LeafiaColors.forestGreen,
          ),
        ),
      ),
    );
  }
}
