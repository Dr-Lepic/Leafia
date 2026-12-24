import 'package:drift/drift.dart' show Value;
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
import 'package:leafia/features/plant_passport/widgets/care_cycle_editor_sheet.dart';
import 'package:leafia/features/plant_passport/widgets/care_cycles_card.dart';
import 'package:leafia/features/plant_passport/widgets/growth_journal_strip.dart';
import 'package:leafia/features/plant_passport/widgets/growth_timeline_slider_sheet.dart';
import 'package:leafia/features/plant_passport/widgets/plant_photo_box.dart';
import 'package:leafia/features/plant_passport/widgets/potted_specs_strip.dart';
import 'package:material_ui/material_ui.dart';

/// Full Plant Passport detail route (`/plants/:id`).
class PlantPassportScreen extends ConsumerStatefulWidget {
  const PlantPassportScreen({super.key, required this.plantId});

  final int plantId;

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

  Future<void> _handleLogSchedule(
    PlantPassportData data,
    CareSchedule schedule,
  ) async {
    final now = ref.read(todayClockProvider)();
    final receipt = await ref
        .read(careDaoProvider)
        .completeScheduleTaskWithReceipt(schedule.id, now: now);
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
        ),
      );
  }

  Future<void> _handleAdHocWater(PlantPassportData data) async {
    final now = ref.read(todayClockProvider)();
    await ref.read(careDaoProvider).logAdHocCare(
      plantId: data.plant.id,
      taskType: CareTaskType.water,
      now: now,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text('Watered ${data.plant.nickname}')),
      );
  }

  Future<void> _handleStillDamp(
    PlantPassportData data,
    CareSchedule schedule,
  ) async {
    final now = ref.read(todayClockProvider)();
    await ref.read(careDaoProvider).markStillDamp(schedule.id, now: now);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Still damp — ${data.plant.nickname} snoozed for 2 days',
          ),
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
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _EditPlantDetailsSheet(plant: data.plant),
    );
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
    final passportAsync = ref.watch(plantPassportStreamProvider(widget.plantId));
    final now = ref.watch(todayClockProvider)();

    return passportAsync.when(
      loading: () => const Scaffold(
        backgroundColor: LeafiaColors.creamCanvas,
        body: Center(
          child: CircularProgressIndicator(color: LeafiaColors.forestGreen),
        ),
      ),
      error: (err, _) => Scaffold(
        backgroundColor: LeafiaColors.creamCanvas,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(LeafiaSpacing.pageMargin),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconButton(
                  onPressed: _navigateBack,
                  icon: const Icon(
                    Icons.arrow_back_rounded,
                    color: LeafiaColors.forestGreen,
                  ),
                ),
                const SizedBox(height: LeafiaSpacing.gutterMd),
                Text(
                  'Could not load Plant Passport',
                  style: LeafiaTypography.headlineMd,
                ),
                const SizedBox(height: LeafiaSpacing.gutterSm),
                Text('$err', style: LeafiaTypography.bodySm),
              ],
            ),
          ),
        ),
      ),
      data: (data) {
        if (data == null) {
          return Scaffold(
            backgroundColor: LeafiaColors.creamCanvas,
            body: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(LeafiaSpacing.pageMargin),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    IconButton(
                      onPressed: _navigateBack,
                      icon: const Icon(
                        Icons.arrow_back_rounded,
                        color: LeafiaColors.forestGreen,
                      ),
                    ),
                    const SizedBox(height: LeafiaSpacing.gutterLg),
                    const Text(
                      'Plant not found',
                      style: LeafiaTypography.headlineMd,
                    ),
                    const SizedBox(height: LeafiaSpacing.gutterSm),
                    const Text(
                      'This plant may have been removed from your collection.',
                      style: LeafiaTypography.bodyMd,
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

        return Scaffold(
          backgroundColor: LeafiaColors.creamCanvas,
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
                                  fallbackColor: LeafiaColors.sageTint,
                                  fallbackIconColor: LeafiaColors.forestGreen,
                                  fallbackIconSize: 64,
                                ),
                                // Subtle gradient scrim for overlay controls
                                DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        LeafiaColors.onCreamCanvas
                                            .withValues(alpha: 0.32),
                                        Colors.transparent,
                                        LeafiaColors.onCreamCanvas
                                            .withValues(alpha: 0.24),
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
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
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
                              color: LeafiaColors.surfaceCard,
                              borderRadius: LeafiaRadii.borderXl,
                              boxShadow: LeafiaShadows.card,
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
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),

                    // Main Passport Content
                    Padding(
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
                            style: LeafiaTypography.headlineLgMobile,
                          ),
                          const SizedBox(height: LeafiaSpacing.gutterXs),
                          Text(
                            plant.speciesName,
                            style: LeafiaTypography.bodyMd.copyWith(
                              color: LeafiaColors.textMuted,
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
                                backgroundColor: LeafiaColors.sageTint,
                                foregroundColor: LeafiaColors.onSageTint,
                              ),
                              _PetSafetyChip(petSafe: plant.petSafe),
                            ],
                          ),
                          if (plant.notes != null &&
                              plant.notes!.trim().isNotEmpty) ...[
                            const SizedBox(height: LeafiaSpacing.gutterMd),
                            Text(
                              plant.notes!.trim(),
                              style: LeafiaTypography.bodyMd.copyWith(
                                color: LeafiaColors.onSurfaceSubtle,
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

                          // Growth Journal Strip
                          GrowthJournalStrip(
                            photos: data.growthPhotos,
                            onAddGhostPhoto: () {
                              context.push('/plants/${plant.id}/ghost-camera');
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
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: Material(
          color: LeafiaColors.surfaceCard.withValues(alpha: 0.92),
          shape: const CircleBorder(),
          elevation: 0,
          child: InkWell(
            onTap: onTap,
            customBorder: const CircleBorder(),
            child: SizedBox(
              width: 40,
              height: 40,
              child: Icon(
                icon,
                size: 20,
                color: LeafiaColors.forestGreen,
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
  });

  final IconData icon;
  final String label;
  final Color backgroundColor;
  final Color foregroundColor;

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
        ],
      ),
    );
  }
}

class _PetSafetyChip extends StatelessWidget {
  const _PetSafetyChip({required this.petSafe});

  final bool? petSafe;

  @override
  Widget build(BuildContext context) {
    final (icon, label, bg, fg) = switch (petSafe) {
      true => (
        Icons.pets_rounded,
        'Pet-Safe',
        LeafiaColors.sageTint,
        LeafiaColors.onSageTint,
      ),
      false => (
        Icons.warning_amber_rounded,
        'Toxic to Pets',
        LeafiaColors.terracottaTint,
        LeafiaColors.onTerracottaTint,
      ),
      null => (
        Icons.pets_rounded,
        'Pet Safety Unknown',
        LeafiaColors.surfaceSubtle,
        LeafiaColors.onSurfaceSubtle,
      ),
    };
    return _IdentityChip(
      icon: icon,
      label: label,
      backgroundColor: bg,
      foregroundColor: fg,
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
        backgroundColor: LeafiaColors.waterBlueDeep,
        foregroundColor: LeafiaColors.onWaterBlueDeep,
        lipColor: LeafiaColors.waterBlueLip,
        fillColor: LeafiaColors.waterTint.withValues(alpha: 0.35),
        onCompleted: onTrigger,
      ),
      CareTaskType.fertilize => HoldToActButton(
        key: buttonKey,
        label: 'Hold to Feed',
        completedLabel: 'Fed',
        icon: Icons.science_rounded,
        backgroundColor: LeafiaColors.forestGreen,
        foregroundColor: LeafiaColors.onForestGreen,
        lipColor: LeafiaColors.forestGreenLip,
        fillColor: LeafiaColors.sageTint.withValues(alpha: 0.28),
        onCompleted: onTrigger,
      ),
      CareTaskType.rotate => TactileButton(
        key: buttonKey,
        label: 'Mark Rotated',
        icon: Icons.rotate_right_rounded,
        backgroundColor: LeafiaColors.terracottaDeep,
        foregroundColor: LeafiaColors.onTerracottaDeep,
        lipColor: LeafiaColors.terracottaLip,
        expand: true,
        onPressed: onTrigger,
      ),
      CareTaskType.mist => TactileButton(
        key: buttonKey,
        label: 'Mark Misted',
        icon: Icons.grain_rounded,
        backgroundColor: LeafiaColors.waterBlueDeep,
        foregroundColor: LeafiaColors.onWaterBlueDeep,
        lipColor: LeafiaColors.waterBlueLip,
        expand: true,
        onPressed: onTrigger,
      ),
      CareTaskType.wipeLeaves => TactileButton(
        key: buttonKey,
        label: 'Mark Wiped',
        icon: Icons.cleaning_services_rounded,
        backgroundColor: LeafiaColors.forestGreen,
        foregroundColor: LeafiaColors.onForestGreen,
        lipColor: LeafiaColors.forestGreenLip,
        expand: true,
        onPressed: onTrigger,
      ),
      CareTaskType.repot => TactileButton(
        key: buttonKey,
        label: 'Mark Repotted',
        icon: Icons.yard_rounded,
        backgroundColor: LeafiaColors.terracottaDeep,
        foregroundColor: LeafiaColors.onTerracottaDeep,
        lipColor: LeafiaColors.terracottaLip,
        expand: true,
        onPressed: onTrigger,
      ),
      CareTaskType.treatment => TactileButton(
        key: buttonKey,
        label: 'Log Treatment',
        icon: Icons.healing_rounded,
        backgroundColor: LeafiaColors.terracottaDeep,
        foregroundColor: LeafiaColors.onTerracottaDeep,
        lipColor: LeafiaColors.terracottaLip,
        expand: true,
        onPressed: onTrigger,
      ),
    };

    return Container(
      decoration: const BoxDecoration(
        color: LeafiaColors.surfaceCard,
        border: Border(
          top: BorderSide(color: LeafiaColors.outlineSubtle),
        ),
        boxShadow: LeafiaShadows.navBar,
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

class _EditPlantDetailsSheet extends ConsumerStatefulWidget {
  const _EditPlantDetailsSheet({required this.plant});

  final Plant plant;

  @override
  ConsumerState<_EditPlantDetailsSheet> createState() =>
      _EditPlantDetailsSheetState();
}

class _EditPlantDetailsSheetState
    extends ConsumerState<_EditPlantDetailsSheet> {
  late final TextEditingController _nicknameController;
  late final TextEditingController _speciesController;
  late final TextEditingController _potSizeController;
  late final TextEditingController _notesController;
  late int _spaceId;
  int? _soilMixId;
  late PotMaterial _potMaterial;
  late bool _hasDrainage;
  late WateringMethod _wateringMethod;
  bool? _petSafe;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final p = widget.plant;
    _nicknameController = TextEditingController(text: p.nickname);
    _speciesController = TextEditingController(text: p.speciesName);
    _potSizeController = TextEditingController(
      text: p.potSizeInches == null
          ? ''
          : (p.potSizeInches == p.potSizeInches!.roundToDouble()
              ? p.potSizeInches!.toInt().toString()
              : p.potSizeInches!.toStringAsFixed(1)),
    );
    _notesController = TextEditingController(text: p.notes ?? '');
    _spaceId = p.spaceId;
    _soilMixId = p.soilMixId;
    _potMaterial = p.potMaterial;
    _hasDrainage = p.hasDrainage;
    _wateringMethod = p.wateringMethod;
    _petSafe = p.petSafe;
  }

  @override
  void dispose() {
    _nicknameController.dispose();
    _speciesController.dispose();
    _potSizeController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final nickname = _nicknameController.text.trim();
    final species = _speciesController.text.trim();
    if (nickname.isEmpty || species.isEmpty || _saving) return;

    setState(() => _saving = true);
    try {
      final parsedSize = double.tryParse(_potSizeController.text.trim());
      final trimmedNotes = _notesController.text.trim();
      await ref.read(plantsDaoProvider).updatePlantFields(
        widget.plant.id,
        PlantsCompanion(
          nickname: Value(nickname),
          speciesName: Value(species),
          spaceId: Value(_spaceId),
          soilMixId: Value(_soilMixId),
          potMaterial: Value(_potMaterial),
          potSizeInches: Value(parsedSize),
          hasDrainage: Value(_hasDrainage),
          wateringMethod: Value(_wateringMethod),
          petSafe: Value(_petSafe),
          notes: Value(trimmedNotes.isEmpty ? null : trimmedNotes),
        ),
      );
      if (mounted) Navigator.of(context).pop(true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final spaces = ref.watch(spacesStreamProvider).asData?.value ?? const [];
    final mixes = ref.watch(soilMixesStreamProvider).asData?.value ?? const [];
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            LeafiaSpacing.gutterXl,
            LeafiaSpacing.gutterMd,
            LeafiaSpacing.gutterXl,
            LeafiaSpacing.gutterXl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: LeafiaColors.outlineSubtle,
                    borderRadius: LeafiaRadii.borderFull,
                  ),
                ),
              ),
              const SizedBox(height: LeafiaSpacing.gutterLg),
              const Text('Edit Plant Details', style: LeafiaTypography.headlineMd),
              const SizedBox(height: LeafiaSpacing.gutterMd),
              const Text('Nickname', style: LeafiaTypography.labelLg),
              const SizedBox(height: LeafiaSpacing.gutterXs),
              TextField(
                controller: _nicknameController,
                textCapitalization: TextCapitalization.words,
              ),
              const SizedBox(height: LeafiaSpacing.gutterMd),
              const Text('Species', style: LeafiaTypography.labelLg),
              const SizedBox(height: LeafiaSpacing.gutterXs),
              TextField(
                controller: _speciesController,
                textCapitalization: TextCapitalization.words,
              ),
              if (spaces.isNotEmpty) ...[
                const SizedBox(height: LeafiaSpacing.gutterMd),
                const Text('Space', style: LeafiaTypography.labelLg),
                const SizedBox(height: LeafiaSpacing.gutterXs),
                DropdownButtonFormField<int>(
                  initialValue: spaces.any((s) => s.id == _spaceId)
                      ? _spaceId
                      : spaces.first.id,
                  items: spaces
                      .map(
                        (s) => DropdownMenuItem<int>(
                          value: s.id,
                          child: Text(s.name),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) setState(() => _spaceId = value);
                  },
                ),
              ],
              const SizedBox(height: LeafiaSpacing.gutterMd),
              const Text('Soil Mix', style: LeafiaTypography.labelLg),
              const SizedBox(height: LeafiaSpacing.gutterXs),
              DropdownButtonFormField<int?>(
                initialValue: mixes.any((m) => m.mix.id == _soilMixId)
                    ? _soilMixId
                    : null,
                items: [
                  const DropdownMenuItem<int?>(
                    value: null,
                    child: Text('Not assigned'),
                  ),
                  ...mixes.map(
                    (m) => DropdownMenuItem<int?>(
                      value: m.mix.id,
                      child: Text(m.mix.name),
                    ),
                  ),
                ],
                onChanged: (value) => setState(() => _soilMixId = value),
              ),
              const SizedBox(height: LeafiaSpacing.gutterMd),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Pot Material',
                          style: LeafiaTypography.labelLg,
                        ),
                        const SizedBox(height: LeafiaSpacing.gutterXs),
                        DropdownButtonFormField<PotMaterial>(
                          initialValue: _potMaterial,
                          items: PotMaterial.values
                              .map(
                                (m) => DropdownMenuItem<PotMaterial>(
                                  value: m,
                                  child: Text(m.displayName),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setState(() => _potMaterial = v);
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: LeafiaSpacing.gutterSm),
                  Expanded(
                    flex: 2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Pot Size (in)',
                          style: LeafiaTypography.labelLg,
                        ),
                        const SizedBox(height: LeafiaSpacing.gutterXs),
                        TextField(
                          controller: _potSizeController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(hintText: '6'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: LeafiaSpacing.gutterMd),
              const Text('Watering Method', style: LeafiaTypography.labelLg),
              const SizedBox(height: LeafiaSpacing.gutterXs),
              DropdownButtonFormField<WateringMethod>(
                initialValue: _wateringMethod,
                items: WateringMethod.values
                    .map(
                      (m) => DropdownMenuItem<WateringMethod>(
                        value: m,
                        child: Text(m.displayName),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _wateringMethod = v);
                },
              ),
              const SizedBox(height: LeafiaSpacing.gutterMd),
              Material(
                color: LeafiaColors.surfaceCard,
                shape: RoundedRectangleBorder(
                  borderRadius: LeafiaRadii.borderMd,
                  side: const BorderSide(color: LeafiaColors.outlineSubtle),
                ),
                clipBehavior: Clip.antiAlias,
                child: SwitchListTile(
                  value: _hasDrainage,
                  onChanged: (v) => setState(() => _hasDrainage = v),
                  activeTrackColor: LeafiaColors.forestGreen,
                  title: const Text(
                    'Drainage Hole',
                    style: LeafiaTypography.labelLg,
                  ),
                ),
              ),
              const SizedBox(height: LeafiaSpacing.gutterMd),
              const Text('Pet Safety', style: LeafiaTypography.labelLg),
              const SizedBox(height: LeafiaSpacing.gutterXs),
              Wrap(
                spacing: LeafiaSpacing.gutterSm,
                children: [
                  ChoiceChip(
                    selected: _petSafe == true,
                    onSelected: (_) => setState(() => _petSafe = true),
                    label: const Text('Pet-Safe'),
                    selectedColor: LeafiaColors.sageTint,
                    showCheckmark: false,
                  ),
                  ChoiceChip(
                    selected: _petSafe == false,
                    onSelected: (_) => setState(() => _petSafe = false),
                    label: const Text('Toxic to Pets'),
                    selectedColor: LeafiaColors.terracottaTint,
                    showCheckmark: false,
                  ),
                  ChoiceChip(
                    selected: _petSafe == null,
                    onSelected: (_) => setState(() => _petSafe = null),
                    label: const Text('Unknown'),
                    selectedColor: LeafiaColors.surfaceSubtle,
                    showCheckmark: false,
                  ),
                ],
              ),
              const SizedBox(height: LeafiaSpacing.gutterMd),
              const Text('Notes', style: LeafiaTypography.labelLg),
              const SizedBox(height: LeafiaSpacing.gutterXs),
              TextField(
                controller: _notesController,
                maxLines: 2,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  hintText: 'Potting history, humidity quirks, etc.',
                ),
              ),
              const SizedBox(height: LeafiaSpacing.gutterLg),
              TactileButton(
                label: 'Save Plant Details',
                icon: Icons.check_rounded,
                backgroundColor: LeafiaColors.forestGreen,
                foregroundColor: LeafiaColors.onForestGreen,
                lipColor: LeafiaColors.forestGreenLip,
                expand: true,
                onPressed: _saving ? null : _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
