import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/core/services/adaptive_watering_scheduler.dart';
import 'package:leafia/core/widgets/hold_to_act_button.dart';
import 'package:leafia/core/widgets/plant_mood_avatar.dart';
import 'package:leafia/core/widgets/tactile_button.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/db/daos/plants_dao.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:leafia/data/providers/database_providers.dart';
import 'package:leafia/data/providers/settings_providers.dart';
import 'package:leafia/data/seed/plant_encyclopedia.dart';
import 'package:leafia/features/explore/widgets/toxicity_breakdown_card.dart';
import 'package:leafia/features/plant_passport/widgets/care_cycle_editor_sheet.dart';
import 'package:leafia/features/plant_passport/widgets/care_cycles_card.dart';
import 'package:leafia/features/plant_passport/widgets/care_history_timeline_card.dart';
import 'package:leafia/features/plant_passport/widgets/growth_journal_strip.dart';
import 'package:leafia/features/plant_passport/widgets/growth_timeline_slider_sheet.dart';
import 'package:leafia/features/plant_passport/widgets/health_diagnostics_card.dart';
import 'package:leafia/features/plant_passport/widgets/plant_photo_box.dart';
import 'package:leafia/features/plant_passport/widgets/potted_specs_strip.dart';
import 'package:leafia/features/plants/widgets/add_edit_plant_sheet.dart';
import 'package:material_ui/material_ui.dart';

/// Full Plant Passport detail route (`/plants/:id`), also embeddable inside
/// the wide-screen two-pane `MyPlantsScreen` master-detail view.
class PlantPassportScreen extends ConsumerStatefulWidget {
  const PlantPassportScreen({
    super.key,
    required this.plantId,
    this.embedded = false,
  });

  final int plantId;
  final bool embedded;

  @override
  ConsumerState<PlantPassportScreen> createState() =>
      _PlantPassportScreenState();
}

class _PlantPassportScreenState extends ConsumerState<PlantPassportScreen> {
  PassportAdaptivePrompt? _adaptivePrompt;

  String _formatMoodSummary(PlantPassportData data, DateTime now) {
    final statusLabel = data.plant.status.displayName;
    final water = data.primaryWaterSchedule;
    if (water == null) {
      return '$statusLabel • No active water schedule';
    }
    final today = AdaptiveWateringScheduler.dateOnly(now);
    final dueDay = AdaptiveWateringScheduler.dateOnly(water.nextDueAt);
    final diffDays = dueDay.difference(today).inDays;

    if (diffDays < 0) {
      final overdue = -diffDays;
      return '$statusLabel • Water overdue by $overdue ${overdue == 1 ? 'day' : 'days'}';
    }
    if (diffDays == 0) {
      return '$statusLabel • Water due today';
    }
    if (diffDays == 1) {
      return '$statusLabel • Next water in 1 day';
    }
    return '$statusLabel • Next water in $diffDays days';
  }

  SeasonalRhythm _activeSeasonalRhythm() {
    return ref.read(seasonalRhythmProvider).asData?.value ??
        SeasonalRhythm.springFall;
  }

  Future<void> _handleLogSchedule(
    PlantPassportData data,
    CareSchedule schedule,
  ) async {
    final now = ref.read(todayClockProvider)();
    final receipt = await ref
        .read(careDaoProvider)
        .completeScheduleTaskWithReceipt(
          schedule.id,
          now: now,
          seasonalRhythm: _activeSeasonalRhythm(),
        );
    if (receipt == null || !mounted) return;

    ref.read(todayUndoStoreProvider.notifier).record(receipt.undoSnapshot);

    if (receipt.completion.shouldSuggestIntervalExtension &&
        receipt.completion.suggestedIntervalDays != null) {
      setState(() {
        _adaptivePrompt = PassportAdaptivePrompt(
          scheduleId: schedule.id,
          plantName: data.plant.nickname,
          currentIntervalDays: schedule.intervalDays,
          suggestedIntervalDays: receipt.completion.suggestedIntervalDays!,
        );
      });
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Logged ${schedule.taskType.displayName} for ${data.plant.nickname}',
          ),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () {
              final snapshot = ref
                  .read(todayUndoStoreProvider.notifier)
                  .take(receipt.undoSnapshot.logId);
              if (snapshot != null) {
                ref.read(careDaoProvider).undoCompletedTasks([snapshot]);
              }
            },
          ),
        ),
      );
  }

  Future<void> _handleAdHocWater(PlantPassportData data) async {
    final now = ref.read(todayClockProvider)();
    final careDao = ref.read(careDaoProvider);
    final logId = await careDao.logAdHocCare(
      plantId: data.plant.id,
      taskType: CareTaskType.water,
      now: now,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Watered ${data.plant.nickname}'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () {
              careDao.undoCompletedLogById(logId, now: now);
            },
          ),
        ),
      );
  }

  Future<void> _handleStillDamp(
    PlantPassportData data,
    CareSchedule schedule,
  ) async {
    final now = ref.read(todayClockProvider)();
    final careDao = ref.read(careDaoProvider);
    final snapshot = await careDao.markStillDamp(schedule.id, now: now);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Still damp — ${data.plant.nickname} snoozed for 2 days',
          ),
          action: snapshot != null
              ? SnackBarAction(
                  label: 'Undo',
                  onPressed: () {
                    careDao.undoCompletedTasks([snapshot]);
                  },
                )
              : null,
        ),
      );
  }

  Future<void> _handleResolveAdaptive({required bool accept}) async {
    final prompt = _adaptivePrompt;
    if (prompt == null) return;
    final now = ref.read(todayClockProvider)();
    await ref.read(careDaoProvider).applyAdaptiveIntervalExtension(
      prompt.scheduleId,
      accept: accept,
      now: now,
      seasonalRhythm: _activeSeasonalRhythm(),
    );
    if (!mounted) return;
    setState(() => _adaptivePrompt = null);
  }

  Future<void> _handleToggleQuarantine(Plant plant) async {
    final nextStatus = plant.status == PlantStatus.quarantined
        ? PlantStatus.thriving
        : PlantStatus.quarantined;
    await ref.read(plantsDaoProvider).updatePlantStatus(plant.id, nextStatus);
  }

  void _openCareCycleEditor({CareSchedule? schedule}) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => CareCycleEditorSheet(
        plantId: widget.plantId,
        existingSchedule: schedule,
      ),
    );
  }

  void _openEditPlantDetails(PlantPassportData data) {
    showAddEditPlantSheet(context, existingPlant: data.plant);
  }

  void _openGrowthTimeline(PlantPassportData data, {int? initialAfterIndex}) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => GrowthTimelineSliderSheet(
        plantName: data.plant.nickname,
        photos: data.growthPhotos,
        initialAfterIndex: initialAfterIndex,
      ),
    );
  }

  void _navigateBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/plants');
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.leafia;
    final passportAsync = ref.watch(plantPassportStreamProvider(widget.plantId));
    final now = ref.watch(todayClockProvider)();

    return passportAsync.when(
      loading: () => Scaffold(
        backgroundColor: palette.canvas,
        body: Center(
          child: CircularProgressIndicator(color: palette.forestGreen),
        ),
      ),
      error: (_, _) => Scaffold(
        backgroundColor: palette.canvas,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(LeafiaSpacing.pageMargin),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconButton(
                  onPressed: _navigateBack,
                  icon: Icon(
                    Icons.arrow_back_rounded,
                    color: palette.forestGreen,
                  ),
                ),
                const SizedBox(height: LeafiaSpacing.gutterMd),
                Text(
                  'Could not load Plant Passport',
                  style: LeafiaTypography.headlineMd.copyWith(
                    color: palette.onCanvas,
                  ),
                ),
                const SizedBox(height: LeafiaSpacing.gutterSm),
                Text(
                  'Something went wrong while reading this plant from your local database. Please try again.',
                  style: LeafiaTypography.bodyMd.copyWith(
                    color: palette.textMuted,
                  ),
                ),
                const SizedBox(height: LeafiaSpacing.gutterMd),
                TactileButton.subtle(
                  label: 'Retry',
                  icon: Icons.refresh_rounded,
                  compact: true,
                  onPressed: () => ref.invalidate(
                    plantPassportStreamProvider(widget.plantId),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      data: (data) {
        if (data == null) {
          return Scaffold(
            backgroundColor: palette.canvas,
            body: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(LeafiaSpacing.pageMargin),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    IconButton(
                      onPressed: _navigateBack,
                      icon: Icon(
                        Icons.arrow_back_rounded,
                        color: palette.forestGreen,
                      ),
                    ),
                    const SizedBox(height: LeafiaSpacing.gutterLg),
                    Text(
                      'Plant not found',
                      style: LeafiaTypography.headlineMd.copyWith(
                        color: palette.onCanvas,
                      ),
                    ),
                    const SizedBox(height: LeafiaSpacing.gutterSm),
                    Text(
                      'This plant may have been removed from your collection.',
                      style: LeafiaTypography.bodyMd.copyWith(
                        color: palette.textMuted,
                      ),
                    ),
                    const SizedBox(height: LeafiaSpacing.gutterMd),
                    TactileButton.subtle(
                      label: 'Back to My Plants',
                      icon: Icons.arrow_back_rounded,
                      compact: true,
                      onPressed: _navigateBack,
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        final plant = data.plant;
        final space = data.space;
        final mood = plantMoodFromStatus(plant.status);
        final nextSchedule = data.nextDueSchedule;
        final encyclopediaMatch = PlantEncyclopedia.findMatch(
          speciesName: plant.speciesName,
          commonName: plant.nickname,
        );
        final toxicityProfile =
            encyclopediaMatch?.toxicity ??
            PlantToxicityProfile.fallbackFromPetSafe(plant.petSafe);

        void openToxicityBreakdown() {
          showToxicityBreakdownSheet(
            context,
            plantTitle: plant.nickname,
            speciesSubtitle: encyclopediaMatch != null
                ? '${encyclopediaMatch.speciesName} (${encyclopediaMatch.family})'
                : plant.speciesName,
            profile: toxicityProfile,
            isEncyclopediaMatch: encyclopediaMatch != null,
          );
        }

        return Scaffold(
          backgroundColor: palette.canvas,
          bottomNavigationBar: _StickyPassportActionBar(
            nextSchedule: nextSchedule,
            onTrigger: () {
              if (nextSchedule != null) {
                _handleLogSchedule(data, nextSchedule);
              } else {
                _handleAdHocWater(data);
              }
            },
          ),
          body: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 256px Hero Header + Floating Mood Card
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        SizedBox(
                          height: 256,
                          width: double.infinity,
                          child: Hero(
                            tag: 'plant-photo-${plant.id}',
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                PlantPhotoBox(
                                  photoPath: plant.coverPhotoPath,
                                  fallbackAssetPath:
                                      encyclopediaMatch?.referencePhotoAsset,
                                  fallbackColor: palette.sageTint,
                                  fallbackIconColor: palette.forestGreen,
                                  fallbackIconSize: 64,
                                ),
                                // Subtle gradient scrim for overlay controls
                                DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        palette.photoScrim.withValues(
                                          alpha: 0.32,
                                        ),
                                        Colors.transparent,
                                        palette.photoScrim.withValues(
                                          alpha: 0.24,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                if ((plant.coverPhotoPath == null ||
                                        plant.coverPhotoPath!.trim().isEmpty) &&
                                    encyclopediaMatch != null)
                                  PositionedDirectional(
                                    start: LeafiaSpacing.pageMargin,
                                    bottom: 42,
                                    child: Container(
                                      key: const ValueKey(
                                        'passport-reference-photo-badge',
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: LeafiaSpacing.gutterSm + 2,
                                        vertical: LeafiaSpacing.gutterXs,
                                      ),
                                      decoration: BoxDecoration(
                                        color: palette.photoScrim.withValues(
                                          alpha: 0.62,
                                        ),
                                        borderRadius: LeafiaRadii.borderFull,
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.photo_library_outlined,
                                            size: 13,
                                            color: LeafiaColors.onForestGreen,
                                          ),
                                          const SizedBox(
                                            width: LeafiaSpacing.gutterXs,
                                          ),
                                          Text(
                                            'Reference photo',
                                            style: LeafiaTypography.labelSm
                                                .copyWith(
                                                  color: LeafiaColors
                                                      .onForestGreen,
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
                        // Top overlay controls
                        Positioned(
                          left: LeafiaSpacing.pageMargin,
                          right: LeafiaSpacing.pageMargin,
                          top: 0,
                          child: SafeArea(
                            bottom: false,
                            child: Padding(
                              padding: const EdgeInsets.only(
                                top: LeafiaSpacing.gutterSm,
                              ),
                              child: Row(
                                mainAxisAlignment: widget.embedded
                                    ? MainAxisAlignment.end
                                    : MainAxisAlignment.spaceBetween,
                                children: [
                                  if (!widget.embedded)
                                    _HeroCircleButton(
                                      icon: Icons.arrow_back_rounded,
                                      tooltip: 'Back',
                                      onTap: _navigateBack,
                                    ),
                                  _HeroCircleButton(
                                    icon: Icons.edit_rounded,
                                    tooltip: 'Edit plant details',
                                    onTap: () => _openEditPlantDetails(data),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        // Floating Mood Card overlapping bottom of hero
                        Positioned(
                          left: LeafiaSpacing.pageMargin,
                          right: LeafiaSpacing.pageMargin,
                          bottom: -30,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: LeafiaSpacing.gutterLg,
                              vertical: LeafiaSpacing.gutterMd,
                            ),
                            decoration: BoxDecoration(
                              color: palette.surfaceCard,
                              borderRadius: LeafiaRadii.borderXl,
                              border: palette.cardBorder,
                              boxShadow: palette.cardShadow,
                            ),
                            child: Row(
                              children: [
                                PlantMoodAvatar(mood: mood, size: 42),
                                const SizedBox(width: LeafiaSpacing.gutterMd),
                                Expanded(
                                  child: Text(
                                    _formatMoodSummary(data, now),
                                    style: LeafiaTypography.tabular(
                                      LeafiaTypography.titleMd,
                                    ).copyWith(color: palette.onSurfaceCard),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),

                    // Main Passport Content (comfortable measure on wide viewports)
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: LeafiaSpacing.maxContentWidth,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(
                            LeafiaSpacing.pageMargin,
                            46,
                            LeafiaSpacing.pageMargin,
                            LeafiaSpacing.section,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Identity Section
                              Text(
                                plant.nickname,
                                style: LeafiaTypography.headlineLgMobile
                                    .copyWith(color: palette.onCanvas),
                              ),
                              const SizedBox(height: LeafiaSpacing.gutterXs),
                              Text(
                                plant.speciesName,
                                style: LeafiaTypography.speciesItalic.copyWith(
                                  color: palette.textMuted,
                                ),
                              ),
                          const SizedBox(height: LeafiaSpacing.gutterMd),
                          Wrap(
                            spacing: LeafiaSpacing.gutterSm,
                            runSpacing: LeafiaSpacing.gutterSm,
                            children: [
                              _IdentityChip(
                                icon: Icons.wb_sunny_outlined,
                                label:
                                    '${space.name} • ${space.lightLevel.displayName}',
                                backgroundColor: palette.sageTint,
                                foregroundColor: palette.onSageTint,
                              ),
                              _PetSafetyChip(
                                petSafe: plant.petSafe,
                                onTap: openToxicityBreakdown,
                              ),
                            ],
                          ),
                          if (plant.notes != null &&
                              plant.notes!.trim().isNotEmpty) ...[
                            const SizedBox(height: LeafiaSpacing.gutterMd),
                            Text(
                              plant.notes!.trim(),
                              style: LeafiaTypography.bodyMd.copyWith(
                                color: palette.onSurfaceSubtle,
                              ),
                            ),
                          ],

                          const SizedBox(height: LeafiaSpacing.section),

                          // 3-Column Potted Specs Strip
                          PottedSpecsStrip(
                            plant: plant,
                            soilMixName: data.soilMix?.name,
                            waterSchedule: data.primaryWaterSchedule,
                            onTapMix: () => context.go('/recipes'),
                          ),

                          const SizedBox(height: LeafiaSpacing.section),

                          // Granular Cats / Dogs / Humans Toxicity Card
                          ToxicityBreakdownCard(
                            key: const ValueKey('passport-toxicity-card'),
                            profile: toxicityProfile,
                            title: 'Toxicity & Safety',
                            subtitle: encyclopediaMatch != null
                                ? '${encyclopediaMatch.family} • ${encyclopediaMatch.commonName}'
                                : 'Tap for safety guidance',
                            showFullDetails: false,
                            onTap: openToxicityBreakdown,
                          ),

                          const SizedBox(height: LeafiaSpacing.section),

                          // Care Cycles Card
                          CareCyclesCard(
                            schedules: data.schedules,
                            fertilizersById: data.fertilizersById,
                            now: now,
                            isQuarantined:
                                plant.status == PlantStatus.quarantined,
                            onToggleQuarantine: () =>
                                _handleToggleQuarantine(plant),
                            onAddCycle: () => _openCareCycleEditor(),
                            onEditCycle: (schedule) =>
                                _openCareCycleEditor(schedule: schedule),
                            onLogCycle: (schedule) =>
                                _handleLogSchedule(data, schedule),
                            onStillDampCycle: (schedule) =>
                                _handleStillDamp(data, schedule),
                            adaptivePrompt: _adaptivePrompt,
                            onAcceptAdaptive: () =>
                                _handleResolveAdaptive(accept: true),
                            onDeclineAdaptive: () =>
                                _handleResolveAdaptive(accept: false),
                          ),

                          const SizedBox(height: LeafiaSpacing.section),

                          // Health & Diagnostics Card
                          HealthDiagnosticsCard(
                            key: const ValueKey(
                              'passport-health-diagnostics-card',
                            ),
                            data: data,
                          ),

                          const SizedBox(height: LeafiaSpacing.section),

                          // Care History Timeline Card
                          CareHistoryTimelineCard(plantId: data.plant.id),

                          const SizedBox(height: LeafiaSpacing.section),

                              // Growth Journal Strip
                              GrowthJournalStrip(
                                photos: data.growthPhotos,
                                onAddGhostPhoto: () {
                                  context.push(
                                    '/plants/${plant.id}/ghost-camera',
                                  );
                                },
                                onTapPhoto: (index) => _openGrowthTimeline(
                                  data,
                                  initialAfterIndex: index,
                                ),
                                onComparePressed: data.growthPhotos.length >= 2
                                    ? () => _openGrowthTimeline(data)
                                    : null,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _HeroCircleButton extends StatelessWidget {
  const _HeroCircleButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.leafia;
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: Material(
          color: Colors.transparent,
          shape: const CircleBorder(),
          child: InkWell(
            onTap: onTap,
            customBorder: const CircleBorder(),
            child: SizedBox(
              width: 48,
              height: 48,
              child: Center(
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: palette.surfaceCard.withValues(alpha: 0.92),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    icon,
                    size: 20,
                    color: palette.forestGreen,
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

class _IdentityChip extends StatelessWidget {
  const _IdentityChip({
    required this.icon,
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
    this.trailingIcon,
  });

  final IconData icon;
  final String label;
  final Color backgroundColor;
  final Color foregroundColor;
  final IconData? trailingIcon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: LeafiaSpacing.gutterMd,
        vertical: LeafiaSpacing.gutterXs + 2,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: LeafiaRadii.borderFull,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: foregroundColor),
          const SizedBox(width: LeafiaSpacing.gutterXs),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: LeafiaTypography.labelSm.copyWith(color: foregroundColor),
            ),
          ),
          if (trailingIcon != null) ...[
            const SizedBox(width: 2),
            Icon(trailingIcon, size: 14, color: foregroundColor),
          ],
        ],
      ),
    );
  }
}

class _PetSafetyChip extends StatelessWidget {
  const _PetSafetyChip({required this.petSafe, required this.onTap});

  final bool? petSafe;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.leafia;
    final (icon, label, bg, fg) = switch (petSafe) {
      true => (
        Icons.pets_rounded,
        'Pet-Safe',
        palette.sageTint,
        palette.onSageTint,
      ),
      false => (
        Icons.warning_amber_rounded,
        'Toxic to Pets',
        palette.terracottaTint,
        palette.onTerracottaTint,
      ),
      null => (
        Icons.pets_rounded,
        'Pet Safety Unknown',
        palette.surfaceSubtle,
        palette.onSurfaceSubtle,
      ),
    };
    return Semantics(
      button: true,
      label: '$label. Tap for Cats, Dogs, and Humans breakdown.',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: const ValueKey('passport-pet-safety-chip'),
          onTap: onTap,
          borderRadius: LeafiaRadii.borderFull,
          child: _IdentityChip(
            icon: icon,
            label: label,
            backgroundColor: bg,
            foregroundColor: fg,
            trailingIcon: Icons.chevron_right_rounded,
          ),
        ),
      ),
    );
  }
}

class _StickyPassportActionBar extends StatelessWidget {
  const _StickyPassportActionBar({
    required this.nextSchedule,
    required this.onTrigger,
  });

  final CareSchedule? nextSchedule;
  final VoidCallback onTrigger;

  @override
  Widget build(BuildContext context) {
    final palette = context.leafia;
    final taskType = nextSchedule?.taskType ?? CareTaskType.water;
    final buttonKey = ValueKey(
      'passport-action-${nextSchedule?.id ?? 0}-${nextSchedule?.lastCompletedAt?.millisecondsSinceEpoch ?? 0}-$taskType',
    );

    final Widget actionButton = switch (taskType) {
      CareTaskType.water => HoldToActButton(
        key: buttonKey,
        label: 'Hold to Water',
        completedLabel: 'Watered',
        icon: Icons.water_drop_rounded,
        backgroundColor: palette.waterBlueDeep,
        foregroundColor: palette.onWaterBlueDeep,
        lipColor: palette.waterBlueLip,
        fillColor: palette.waterWaveFill,
        onCompleted: onTrigger,
      ),
      CareTaskType.fertilize => HoldToActButton(
        key: buttonKey,
        label: 'Hold to Feed',
        completedLabel: 'Fed',
        icon: Icons.science_rounded,
        backgroundColor: palette.forestGreen,
        foregroundColor: palette.onForestGreen,
        lipColor: palette.forestGreenLip,
        fillColor: palette.feedWaveFill,
        onCompleted: onTrigger,
      ),
      CareTaskType.rotate => TactileButton(
        key: buttonKey,
        label: 'Mark Rotated',
        icon: Icons.rotate_right_rounded,
        backgroundColor: palette.terracottaDeep,
        foregroundColor: palette.onTerracottaDeep,
        lipColor: palette.terracottaLip,
        expand: true,
        onPressed: onTrigger,
      ),
      CareTaskType.mist => TactileButton(
        key: buttonKey,
        label: 'Mark Misted',
        icon: Icons.grain_rounded,
        backgroundColor: palette.waterBlueDeep,
        foregroundColor: palette.onWaterBlueDeep,
        lipColor: palette.waterBlueLip,
        expand: true,
        onPressed: onTrigger,
      ),
      CareTaskType.wipeLeaves => TactileButton(
        key: buttonKey,
        label: 'Mark Wiped',
        icon: Icons.cleaning_services_rounded,
        backgroundColor: palette.forestGreen,
        foregroundColor: palette.onForestGreen,
        lipColor: palette.forestGreenLip,
        expand: true,
        onPressed: onTrigger,
      ),
      CareTaskType.repot => TactileButton(
        key: buttonKey,
        label: 'Mark Repotted',
        icon: Icons.yard_rounded,
        backgroundColor: palette.terracottaDeep,
        foregroundColor: palette.onTerracottaDeep,
        lipColor: palette.terracottaLip,
        expand: true,
        onPressed: onTrigger,
      ),
      CareTaskType.treatment => TactileButton(
        key: buttonKey,
        label: 'Log Treatment',
        icon: Icons.healing_rounded,
        backgroundColor: palette.terracottaDeep,
        foregroundColor: palette.onTerracottaDeep,
        lipColor: palette.terracottaLip,
        expand: true,
        onPressed: onTrigger,
      ),
    };

    return Container(
      decoration: BoxDecoration(
        color: palette.surfaceCard,
        border: Border(
          top: BorderSide(color: palette.outlineSubtle),
        ),
        boxShadow: palette.navBarShadow,
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            LeafiaSpacing.pageMargin,
            LeafiaSpacing.gutterMd,
            LeafiaSpacing.pageMargin,
            LeafiaSpacing.gutterMd,
          ),
          child: actionButton,
        ),
      ),
    );
  }
}
