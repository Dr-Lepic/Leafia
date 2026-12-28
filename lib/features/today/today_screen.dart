import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/core/services/adaptive_watering_scheduler.dart';
import 'package:leafia/core/widgets/queue_complete_celebration.dart';
import 'package:leafia/core/widgets/tactile_button.dart';
import 'package:leafia/data/db/daos/care_dao.dart';
import 'package:leafia/data/providers/database_providers.dart';
import 'package:leafia/data/providers/settings_providers.dart';
import 'package:leafia/data/seed/demo_seed.dart';
import 'package:leafia/features/settings/settings_screen.dart';
import 'package:leafia/features/today/widgets/batch_zone_banner.dart';
import 'package:leafia/features/today/widgets/care_task_card.dart';
import 'package:leafia/features/today/widgets/completed_today_accordion.dart';
import 'package:leafia/features/today/widgets/quick_action_sheet.dart';
import 'package:leafia/features/today/widgets/space_filter_pills.dart';
import 'package:leafia/features/today/widgets/today_header.dart';
import 'package:material_ui/material_ui.dart';

class _AdaptiveExtensionPrompt {
  const _AdaptiveExtensionPrompt({
    required this.scheduleId,
    required this.plantName,
    required this.currentIntervalDays,
    required this.suggestedIntervalDays,
  });

  final int scheduleId;
  final String plantName;
  final int currentIntervalDays;
  final int suggestedIntervalDays;
}

class _ZoneBatchCandidate {
  const _ZoneBatchCandidate({
    required this.spaceId,
    required this.spaceName,
    required this.dueCount,
  });

  final int spaceId;
  final String spaceName;
  final int dueCount;
}

class TodayScreen extends ConsumerStatefulWidget {
  const TodayScreen({super.key});

  @override
  ConsumerState<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends ConsumerState<TodayScreen> {
  _AdaptiveExtensionPrompt? _adaptivePrompt;
  int? _previousAllDueCount;
  int _celebrationTrigger = 0;

  SeasonalRhythm _activeSeasonalRhythm() {
    return ref.read(seasonalRhythmProvider).asData?.value ??
        SeasonalRhythm.springFall;
  }

  String? _seasonalBadgeLabel(SeasonalRhythm rhythm) {
    return switch (rhythm) {
      SeasonalRhythm.summer => 'Summer • ~15% sooner',
      SeasonalRhythm.springFall => null,
      SeasonalRhythm.monsoonWinter => 'Monsoon–Winter • +25% stretch',
    };
  }

  _ZoneBatchCandidate? _resolveBatchCandidate(List<DueCareTask> visibleTasks) {
    if (visibleTasks.length < 2) return null;

    final countsBySpace = <int, int>{};
    final namesBySpace = <int, String>{};
    for (final task in visibleTasks) {
      countsBySpace.update(task.space.id, (v) => v + 1, ifAbsent: () => 1);
      namesBySpace[task.space.id] = task.space.name;
    }

    _ZoneBatchCandidate? best;
    for (final entry in countsBySpace.entries) {
      if (entry.value >= 2 &&
          (best == null || entry.value > best.dueCount)) {
        best = _ZoneBatchCandidate(
          spaceId: entry.key,
          spaceName: namesBySpace[entry.key]!,
          dueCount: entry.value,
        );
      }
    }
    return best;
  }

  Future<void> _handleCompleteTask(DueCareTask task) async {
    final now = ref.read(todayClockProvider)();
    final receipt = await ref
        .read(careDaoProvider)
        .completeScheduleTaskWithReceipt(
          task.schedule.id,
          now: now,
          seasonalRhythm: _activeSeasonalRhythm(),
        );
    if (receipt == null || !mounted) return;

    ref.read(todayUndoStoreProvider.notifier).record(receipt.undoSnapshot);

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Logged ${task.schedule.taskType.displayName} for ${task.plant.nickname}',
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

    if (receipt.completion.shouldSuggestIntervalExtension &&
        receipt.completion.suggestedIntervalDays != null) {
      setState(() {
        _adaptivePrompt = _AdaptiveExtensionPrompt(
          scheduleId: task.schedule.id,
          plantName: task.plant.nickname,
          currentIntervalDays: task.schedule.intervalDays,
          suggestedIntervalDays: receipt.completion.suggestedIntervalDays!,
        );
      });
    }
  }

  Future<void> _handleStillDamp(DueCareTask task) async {
    final now = ref.read(todayClockProvider)();
    final careDao = ref.read(careDaoProvider);
    final snapshot = await careDao.markStillDamp(task.schedule.id, now: now);
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Still damp — ${task.plant.nickname} snoozed for 2 days',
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

  Future<void> _handleSnooze(DueCareTask task) async {
    final now = ref.read(todayClockProvider)();
    final careDao = ref.read(careDaoProvider);
    final snapshot = await careDao.snoozeSchedule(
      task.schedule.id,
      now: now,
      days: 1,
    );
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Snoozed ${task.plant.nickname} until tomorrow'),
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

  Future<void> _handleLogZone(_ZoneBatchCandidate candidate) async {
    final now = ref.read(todayClockProvider)();
    final receipts = await ref
        .read(careDaoProvider)
        .completeZoneTasksWithReceipts(
          candidate.spaceId,
          now: now,
          seasonalRhythm: _activeSeasonalRhythm(),
        );
    if (receipts.isEmpty || !mounted) return;

    final snapshots = receipts.map((r) => r.undoSnapshot).toList();
    ref.read(todayUndoStoreProvider.notifier).recordAll(snapshots);

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Logged ${receipts.length} tasks in ${candidate.spaceName}',
          ),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () {
              ref.read(careDaoProvider).undoCompletedTasks(snapshots);
            },
          ),
        ),
      );
  }

  Future<void> _handleUndoCompletedItem(CompletedCareLogItem item) async {
    final snapshot =
        ref.read(todayUndoStoreProvider.notifier).take(item.log.id);
    if (snapshot != null) {
      await ref.read(careDaoProvider).undoCompletedTasks([snapshot]);
    } else {
      final now = ref.read(todayClockProvider)();
      await ref
          .read(careDaoProvider)
          .undoCompletedLogById(item.log.id, now: now);
    }
  }

  Future<void> _handleResolveAdaptivePrompt({required bool accept}) async {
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

  void _openQuickActionSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const QuickActionSheet(),
    );
  }

  void _openSettings() {
    HapticFeedback.selectionClick();
    if (GoRouter.maybeOf(context) != null) {
      context.push('/settings');
    } else {
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.leafia;
    final now = ref.watch(todayClockProvider)();
    final weather = ref.watch(todayWeatherProvider);
    final seasonalRhythm =
        ref.watch(seasonalRhythmProvider).asData?.value ??
        SeasonalRhythm.springFall;
    final selectedSpaceId = ref.watch(selectedSpaceFilterProvider);
    final spaces = ref.watch(spacesStreamProvider).asData?.value ?? const [];
    final plants = ref.watch(plantsStreamProvider).asData?.value ?? const [];
    final allDueAsync = ref.watch(allDueSchedulesStreamProvider);
    final visibleDueAsync = ref.watch(dueSchedulesStreamProvider);
    final completedToday =
        ref.watch(completedTodayStreamProvider).asData?.value ?? const [];

    final allDue = allDueAsync.asData?.value ?? const <DueCareTask>[];
    final visibleDue = visibleDueAsync.asData?.value ?? const <DueCareTask>[];

    // Trigger queue-complete celebration when pending due transitions >=1 -> 0.
    if (allDueAsync.hasValue) {
      final prev = _previousAllDueCount;
      if (prev != null &&
          prev > 0 &&
          allDue.isEmpty &&
          completedToday.isNotEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            setState(() => _celebrationTrigger++);
          }
        });
      }
      _previousAllDueCount = allDue.length;
    }

    final totalTodayTasks = completedToday.length + allDue.length;
    final batchCandidate = _resolveBatchCandidate(visibleDue);

    return Stack(
      children: [
        SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              LeafiaSpacing.pageMargin,
              LeafiaSpacing.gutterLg,
              LeafiaSpacing.pageMargin,
              LeafiaSpacing.section,
            ),
            children: [
              TodayHeader(
                now: now,
                weather: weather,
                completedCount: completedToday.length,
                totalCount: totalTodayTasks,
                onQuickAddPressed: _openQuickActionSheet,
                onSettingsPressed: _openSettings,
                seasonalBadgeLabel: _seasonalBadgeLabel(seasonalRhythm),
              ),
              if (spaces.isNotEmpty) ...[
                const SizedBox(height: LeafiaSpacing.gutterMd),
                SpaceFilterPills(
                  spaces: spaces,
                  selectedSpaceId: selectedSpaceId,
                  onSelectSpace: (spaceId) {
                    ref
                        .read(selectedSpaceFilterProvider.notifier)
                        .selectSpace(spaceId);
                  },
                ),
              ],
              if (_adaptivePrompt != null) ...[
                const SizedBox(height: LeafiaSpacing.gutterMd),
                _AdaptiveSuggestionBanner(
                  prompt: _adaptivePrompt!,
                  onUpdate: () => _handleResolveAdaptivePrompt(accept: true),
                  onKeep: () => _handleResolveAdaptivePrompt(accept: false),
                ),
              ],
              if (batchCandidate != null) ...[
                const SizedBox(height: LeafiaSpacing.gutterMd),
                BatchZoneBanner(
                  spaceName: batchCandidate.spaceName,
                  dueCount: batchCandidate.dueCount,
                  onLogZone: () => _handleLogZone(batchCandidate),
                ),
              ],
              const SizedBox(height: LeafiaSpacing.gutterMd),
              if (visibleDueAsync.isLoading && !visibleDueAsync.hasValue)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: LeafiaSpacing.section,
                  ),
                  child: Center(
                    child: CircularProgressIndicator(
                      color: palette.forestGreen,
                    ),
                  ),
                )
              else if (plants.isEmpty && completedToday.isEmpty)
                _EmptyGardenCard(
                  onLoadSample: () async {
                    final db = ref.read(appDatabaseProvider);
                    await DemoSeed.seedSampleData(db, now: now);
                  },
                )
              else if (visibleDue.isEmpty)
                _AllCaughtUpCard(isFiltered: selectedSpaceId != null)
              else
                Column(
                  children: [
                    for (var i = 0; i < visibleDue.length; i++) ...[
                      CareTaskCard(
                        key: ValueKey(visibleDue[i].schedule.id),
                        task: visibleDue[i],
                        onComplete: () => _handleCompleteTask(visibleDue[i]),
                        onStillDamp: () => _handleStillDamp(visibleDue[i]),
                        onSnooze: () => _handleSnooze(visibleDue[i]),
                        onTapCard: () {
                          context.push('/plants/${visibleDue[i].plant.id}');
                        },
                      ),
                      if (i < visibleDue.length - 1)
                        const SizedBox(height: LeafiaSpacing.gutterMd),
                    ],
                  ],
                ),
              if (completedToday.isNotEmpty) ...[
                const SizedBox(height: LeafiaSpacing.gutterMd),
                CompletedTodayAccordion(
                  items: completedToday,
                  onUndoItem: _handleUndoCompletedItem,
                ),
              ],
            ],
          ),
        ),
        Positioned.fill(
          child: QueueCompleteCelebration(triggerCount: _celebrationTrigger),
        ),
      ],
    );
  }
}

class _AdaptiveSuggestionBanner extends StatelessWidget {
  const _AdaptiveSuggestionBanner({
    required this.prompt,
    required this.onUpdate,
    required this.onKeep,
  });

  final _AdaptiveExtensionPrompt prompt;
  final VoidCallback onUpdate;
  final VoidCallback onKeep;

  @override
  Widget build(BuildContext context) {
    final palette = context.leafia;
    return Container(
      padding: const EdgeInsets.all(LeafiaSpacing.gutterLg),
      decoration: BoxDecoration(
        color: palette.waterTint,
        borderRadius: LeafiaRadii.borderLg,
        border: Border.all(
          color: palette.waterBlue.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.water_drop_rounded,
                size: 18,
                color: palette.waterBlueDeep,
              ),
              const SizedBox(width: LeafiaSpacing.gutterSm),
              Expanded(
                child: Text(
                  "Still damp often — extend ${prompt.plantName}'s watering interval from ${prompt.currentIntervalDays} to ${prompt.suggestedIntervalDays} days?",
                  style: LeafiaTypography.tabular(
                    LeafiaTypography.bodyMd,
                  ).copyWith(color: palette.onWaterTint),
                ),
              ),
            ],
          ),
          const SizedBox(height: LeafiaSpacing.gutterSm),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TactileButton.subtle(
                label: 'Keep',
                compact: true,
                onPressed: onKeep,
              ),
              const SizedBox(width: LeafiaSpacing.gutterSm),
              TactileButton(
                label: 'Update',
                compact: true,
                backgroundColor: palette.waterBlueDeep,
                foregroundColor: palette.onWaterBlueDeep,
                onPressed: onUpdate,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EmptyGardenCard extends StatelessWidget {
  const _EmptyGardenCard({required this.onLoadSample});

  final VoidCallback onLoadSample;

  @override
  Widget build(BuildContext context) {
    final palette = context.leafia;
    return Container(
      padding: const EdgeInsets.all(LeafiaSpacing.gutterXl),
      decoration: BoxDecoration(
        color: palette.surfaceCard,
        borderRadius: LeafiaRadii.borderXl,
        border: palette.cardBorder,
        boxShadow: palette.cardShadow,
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: palette.sageTint,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.eco_rounded,
              color: palette.forestGreen,
              size: 28,
            ),
          ),
          const SizedBox(height: LeafiaSpacing.gutterMd),
          Text(
            'Your conservatory is quiet',
            style: LeafiaTypography.headlineMd.copyWith(
              color: palette.onSurfaceCard,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: LeafiaSpacing.gutterXs),
          Text(
            'Load a sample veranda & indoor collection to try adaptive watering and care logging right away.',
            style: LeafiaTypography.bodyMd.copyWith(color: palette.textMuted),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: LeafiaSpacing.gutterLg),
          TactileButton(
            label: 'Load Sample Garden',
            icon: Icons.auto_awesome_rounded,
            backgroundColor: palette.forestGreen,
            foregroundColor: palette.onForestGreen,
            lipColor: palette.forestGreenLip,
            expand: true,
            onPressed: onLoadSample,
          ),
        ],
      ),
    );
  }
}

class _AllCaughtUpCard extends StatelessWidget {
  const _AllCaughtUpCard({required this.isFiltered});

  final bool isFiltered;

  @override
  Widget build(BuildContext context) {
    final palette = context.leafia;
    return Container(
      padding: const EdgeInsets.all(LeafiaSpacing.gutterXl),
      decoration: BoxDecoration(
        color: palette.surfaceCard,
        borderRadius: LeafiaRadii.borderXl,
        border: palette.cardBorder,
        boxShadow: palette.cardShadow,
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: palette.sageTint,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.check_circle_rounded,
              color: palette.successLeaf,
              size: 26,
            ),
          ),
          const SizedBox(width: LeafiaSpacing.gutterMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isFiltered
                      ? 'All caught up in this space'
                      : 'All caught up for today!',
                  style: LeafiaTypography.titleMd.copyWith(
                    color: palette.onSurfaceCard,
                  ),
                ),
                const SizedBox(height: LeafiaSpacing.gutterXs),
                Text(
                  'Every potted plant in this queue is happy and tended.',
                  style: LeafiaTypography.bodySm.copyWith(
                    color: palette.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
