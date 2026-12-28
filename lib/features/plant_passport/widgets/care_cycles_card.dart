import 'package:leafia/app/theme.dart';
import 'package:leafia/core/services/adaptive_watering_scheduler.dart';
import 'package:leafia/core/widgets/tactile_button.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:material_ui/material_ui.dart';

/// Prompt payload displayed when adaptive watering suggests extending a cycle.
class PassportAdaptivePrompt {
  const PassportAdaptivePrompt({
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

/// Divided white card listing all care schedules for a plant, with inline
/// quick actions (`Still Damp` + `Log`), row tap to edit, `+ Add Cycle`,
/// Quarantine toggle chip, and optional adaptive extension banner.
class CareCyclesCard extends StatelessWidget {
  const CareCyclesCard({
    super.key,
    required this.schedules,
    required this.fertilizersById,
    required this.now,
    required this.isQuarantined,
    required this.onToggleQuarantine,
    required this.onAddCycle,
    required this.onEditCycle,
    required this.onLogCycle,
    required this.onStillDampCycle,
    this.adaptivePrompt,
    this.onAcceptAdaptive,
    this.onDeclineAdaptive,
  });

  final List<CareSchedule> schedules;
  final Map<int, Fertilizer> fertilizersById;
  final DateTime now;
  final bool isQuarantined;
  final VoidCallback onToggleQuarantine;
  final VoidCallback onAddCycle;
  final void Function(CareSchedule schedule) onEditCycle;
  final void Function(CareSchedule schedule) onLogCycle;
  final void Function(CareSchedule schedule) onStillDampCycle;
  final PassportAdaptivePrompt? adaptivePrompt;
  final VoidCallback? onAcceptAdaptive;
  final VoidCallback? onDeclineAdaptive;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text('Care Cycles', style: LeafiaTypography.headlineMd),
            ),
            TactileButton(
              label: '+ Add Cycle',
              compact: true,
              backgroundColor: context.leafia.sageTint,
              foregroundColor: context.leafia.onSageTint,
              borderColor: context.leafia.sageBorder,
              onPressed: onAddCycle,
            ),
          ],
        ),
        const SizedBox(height: LeafiaSpacing.gutterSm),
        _QuarantineToggleChip(
          isQuarantined: isQuarantined,
          onTap: onToggleQuarantine,
        ),
        if (adaptivePrompt != null) ...[
          const SizedBox(height: LeafiaSpacing.gutterMd),
          _AdaptiveBanner(
            prompt: adaptivePrompt!,
            onUpdate: onAcceptAdaptive,
            onKeep: onDeclineAdaptive,
          ),
        ],
        const SizedBox(height: LeafiaSpacing.gutterMd),
        Container(
          decoration: BoxDecoration(
            color: context.leafia.surfaceCard,
            borderRadius: LeafiaRadii.borderXl,
            boxShadow: context.leafia.cardShadow,
          ),
          child: schedules.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(LeafiaSpacing.gutterXl),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: context.leafia.sageTint,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.event_repeat_rounded,
                          color: context.leafia.forestGreen,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: LeafiaSpacing.gutterMd),
                      const Expanded(
                        child: Text(
                          'No care cycles yet. Tap + Add Cycle to set up watering, feeding, or pot rotation.',
                          style: LeafiaTypography.bodySm,
                        ),
                      ),
                    ],
                  ),
                )
              : Column(
                  children: [
                    for (var i = 0; i < schedules.length; i++) ...[
                      _CareCycleRow(
                        schedule: schedules[i],
                        fertilizer: schedules[i].fertilizerId != null
                            ? fertilizersById[schedules[i].fertilizerId!]
                            : null,
                        now: now,
                        onTap: () => onEditCycle(schedules[i]),
                        onLog: () => onLogCycle(schedules[i]),
                        onStillDamp: schedules[i].taskType == CareTaskType.water
                            ? () => onStillDampCycle(schedules[i])
                            : null,
                      ),
                      if (i < schedules.length - 1)
                        Divider(
                          height: 1,
                          indent: LeafiaSpacing.gutterLg,
                          endIndent: LeafiaSpacing.gutterLg,
                          color: context.leafia.outlineSubtle,
                        ),
                    ],
                  ],
                ),
        ),
        if (schedules.any((s) => s.taskType == CareTaskType.water)) ...[
          const SizedBox(height: LeafiaSpacing.gutterSm),
          Row(
            key: const ValueKey('care-cycles-adaptive-hint'),
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(
                  Icons.info_outline_rounded,
                  size: 14,
                  color: context.leafia.textMuted,
                ),
              ),
              const SizedBox(width: LeafiaSpacing.gutterXs),
              Expanded(
                child: Text(
                  'Adaptive watering: tapping Still Damp snoozes 2 days and suggests a longer interval after 2 damp cycles.',
                  style: LeafiaTypography.bodySm.copyWith(
                    color: context.leafia.textMuted,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _QuarantineToggleChip extends StatelessWidget {
  const _QuarantineToggleChip({
    required this.isQuarantined,
    required this.onTap,
  });

  final bool isQuarantined;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      toggled: isQuarantined,
      label: isQuarantined ? 'Quarantined' : 'Quarantine',
      child: InkWell(
        onTap: onTap,
        borderRadius: LeafiaRadii.borderFull,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: LeafiaSpacing.gutterMd,
            vertical: LeafiaSpacing.gutterSm,
          ),
          decoration: BoxDecoration(
            color: isQuarantined
                ? context.leafia.terracottaTint
                : context.leafia.surfaceCard,
            borderRadius: LeafiaRadii.borderFull,
            border: Border.all(
              color: isQuarantined
                  ? context.leafia.sunAmber
                  : context.leafia.outlineSubtle,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.shield_outlined,
                size: 15,
                color: isQuarantined
                    ? context.leafia.onTerracottaTint
                    : context.leafia.textMuted,
              ),
              const SizedBox(width: LeafiaSpacing.gutterXs),
              Text(
                isQuarantined ? 'Quarantined' : 'Quarantine',
                style: LeafiaTypography.labelSm.copyWith(
                  color: isQuarantined
                      ? context.leafia.onTerracottaTint
                      : context.leafia.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AdaptiveBanner extends StatelessWidget {
  const _AdaptiveBanner({
    required this.prompt,
    this.onUpdate,
    this.onKeep,
  });

  final PassportAdaptivePrompt prompt;
  final VoidCallback? onUpdate;
  final VoidCallback? onKeep;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(LeafiaSpacing.gutterLg),
      decoration: BoxDecoration(
        color: context.leafia.waterTint,
        borderRadius: LeafiaRadii.borderLg,
        border: Border.all(
          color: context.leafia.waterBlue.withValues(alpha: 0.35),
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
                color: context.leafia.waterBlueDeep,
              ),
              const SizedBox(width: LeafiaSpacing.gutterSm),
              Expanded(
                child: Text(
                  "Still damp often — extend ${prompt.plantName}'s watering interval from ${prompt.currentIntervalDays} to ${prompt.suggestedIntervalDays} days?",
                  style: LeafiaTypography.tabular(
                    LeafiaTypography.bodyMd,
                  ).copyWith(color: context.leafia.onWaterTint),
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
                backgroundColor: context.leafia.waterBlueDeep,
                foregroundColor: context.leafia.onWaterBlueDeep,
                onPressed: onUpdate,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CareCycleRow extends StatelessWidget {
  const _CareCycleRow({
    required this.schedule,
    required this.fertilizer,
    required this.now,
    required this.onTap,
    required this.onLog,
    this.onStillDamp,
  });

  final CareSchedule schedule;
  final Fertilizer? fertilizer;
  final DateTime now;
  final VoidCallback onTap;
  final VoidCallback onLog;
  final VoidCallback? onStillDamp;

  (Color bg, Color fg, IconData icon, String title) _styleForTask(
    LeafiaPalette palette,
  ) {
    return switch (schedule.taskType) {
      CareTaskType.water => (
        palette.waterTint,
        palette.waterBlueDeep,
        Icons.water_drop_rounded,
        'Watering',
      ),
      CareTaskType.fertilize => (
        palette.sageTint,
        palette.forestGreen,
        Icons.science_rounded,
        fertilizer != null ? 'Fertilizing • ${fertilizer!.name}' : 'Fertilizing',
      ),
      CareTaskType.rotate => (
        palette.terracottaTint,
        palette.terracottaDeep,
        Icons.rotate_right_rounded,
        'Pot Rotation',
      ),
      CareTaskType.mist => (
        palette.waterTint,
        palette.waterBlueDeep,
        Icons.grain_rounded,
        'Misting',
      ),
      CareTaskType.wipeLeaves => (
        palette.sageTint,
        palette.forestGreen,
        Icons.cleaning_services_rounded,
        'Leaf Wipe',
      ),
      CareTaskType.repot => (
        palette.terracottaTint,
        palette.terracottaDeep,
        Icons.yard_rounded,
        'Repotting',
      ),
      CareTaskType.treatment => (
        palette.terracottaTint,
        palette.terracottaDeep,
        Icons.healing_rounded,
        'Treatment',
      ),
    };
  }

  String _formatCadenceAndDue() {
    final today = AdaptiveWateringScheduler.dateOnly(now);
    final dueDay = AdaptiveWateringScheduler.dateOnly(schedule.nextDueAt);
    final diffDays = dueDay.difference(today).inDays;

    final String dueText;
    if (!schedule.isActive) {
      dueText = 'Paused';
    } else if (diffDays < 0) {
      final overdue = -diffDays;
      dueText = 'Overdue ${overdue}d';
    } else if (diffDays == 0) {
      dueText = 'Due today';
    } else if (diffDays == 1) {
      dueText = 'In 1 day';
    } else {
      dueText = 'In $diffDays days';
    }

    final adaptiveTag =
        schedule.taskType == CareTaskType.water && schedule.adaptiveEnabled
            ? ' • Adaptive'
            : '';
    return 'Every ${schedule.intervalDays}d$adaptiveTag • $dueText';
  }

  @override
  Widget build(BuildContext context) {
    final (bg, fg, icon, title) = _styleForTask(context.leafia);
    final note = schedule.customNote?.trim();

    return InkWell(
      onTap: onTap,
      borderRadius: LeafiaRadii.borderXl,
      child: Padding(
        padding: const EdgeInsets.all(LeafiaSpacing.gutterLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: bg,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 20, color: fg),
                ),
                const SizedBox(width: LeafiaSpacing.gutterMd),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: LeafiaTypography.titleMd.copyWith(
                          color: schedule.isActive
                              ? context.leafia.onSurfaceCard
                              : context.leafia.textMuted,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _formatCadenceAndDue(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: LeafiaTypography.tabular(
                          LeafiaTypography.bodySm,
                        ),
                      ),
                      if (note != null && note.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          note,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: LeafiaTypography.bodySm.copyWith(
                            color: context.leafia.onSurfaceSubtle,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: LeafiaSpacing.gutterSm),
                if (onStillDamp == null)
                  TactileButton(
                    label: 'Log',
                    compact: true,
                    backgroundColor: bg,
                    foregroundColor: fg,
                    onPressed: schedule.isActive ? onLog : null,
                  ),
              ],
            ),
            if (onStillDamp != null) ...[
              const SizedBox(height: LeafiaSpacing.gutterMd),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TactileButton.subtle(
                    label: 'Still Damp',
                    compact: true,
                    onPressed: schedule.isActive ? onStillDamp : null,
                  ),
                  const SizedBox(width: LeafiaSpacing.gutterSm),
                  TactileButton(
                    label: 'Log',
                    compact: true,
                    backgroundColor: context.leafia.waterBlueDeep,
                    foregroundColor: context.leafia.onWaterBlueDeep,
                    onPressed: schedule.isActive ? onLog : null,
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
