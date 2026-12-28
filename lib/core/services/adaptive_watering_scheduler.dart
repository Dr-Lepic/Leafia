import 'package:leafia/data/db/enums.dart';

/// Optional seasonal watering cadence multiplier applied to adaptive schedules.
enum SeasonalRhythm {
  summer(
    displayName: 'Summer',
    subtitle: 'Warmer & drier • water ~15% sooner',
    wateringFactor: 0.85,
  ),
  springFall(
    displayName: 'Spring / Fall',
    subtitle: 'Balanced rhythm • standard schedule',
    wateringFactor: 1.0,
  ),
  monsoonWinter(
    displayName: 'Monsoon / Winter',
    subtitle: 'Humid or cooler • stretch watering ~25%',
    wateringFactor: 1.25,
  );

  const SeasonalRhythm({
    required this.displayName,
    required this.subtitle,
    required this.wateringFactor,
  });

  final String displayName;
  final String subtitle;
  final double wateringFactor;

  /// Parses a stored enum name with safe fallback to [SeasonalRhythm.springFall].
  static SeasonalRhythm fromName(String? raw) {
    if (raw == null || raw.isEmpty) return SeasonalRhythm.springFall;
    for (final value in SeasonalRhythm.values) {
      if (value.name == raw) return value;
    }
    return SeasonalRhythm.springFall;
  }
}

/// Snapshot of a care schedule's adaptive scheduling fields.
class AdaptiveScheduleState {
  const AdaptiveScheduleState({
    required this.taskType,
    required this.intervalDays,
    required this.adaptiveEnabled,
    required this.nextDueAt,
    this.lastCompletedAt,
    this.snoozeCountCurrentCycle = 0,
    this.consecutiveSnoozeCycles = 0,
  });

  final CareTaskType taskType;
  final int intervalDays;
  final bool adaptiveEnabled;
  final DateTime nextDueAt;
  final DateTime? lastCompletedAt;
  final int snoozeCountCurrentCycle;
  final int consecutiveSnoozeCycles;

  AdaptiveScheduleState copyWith({
    CareTaskType? taskType,
    int? intervalDays,
    bool? adaptiveEnabled,
    DateTime? nextDueAt,
    DateTime? lastCompletedAt,
    int? snoozeCountCurrentCycle,
    int? consecutiveSnoozeCycles,
  }) {
    return AdaptiveScheduleState(
      taskType: taskType ?? this.taskType,
      intervalDays: intervalDays ?? this.intervalDays,
      adaptiveEnabled: adaptiveEnabled ?? this.adaptiveEnabled,
      nextDueAt: nextDueAt ?? this.nextDueAt,
      lastCompletedAt: lastCompletedAt ?? this.lastCompletedAt,
      snoozeCountCurrentCycle:
          snoozeCountCurrentCycle ?? this.snoozeCountCurrentCycle,
      consecutiveSnoozeCycles:
          consecutiveSnoozeCycles ?? this.consecutiveSnoozeCycles,
    );
  }
}

/// Outcome of completing a care task, including optional adaptive suggestion.
class TaskCompletionResult {
  const TaskCompletionResult({
    required this.nextState,
    required this.shouldSuggestIntervalExtension,
    this.suggestedIntervalDays,
  });

  final AdaptiveScheduleState nextState;
  final bool shouldSuggestIntervalExtension;
  final int? suggestedIntervalDays;
}

/// Pure scheduling rules for adaptive "Still Damp" watering and general snoozing.
abstract final class AdaptiveWateringScheduler {
  static const int stillDampDelayDays = 2;
  static const int minIntervalDays = 1;
  static const int maxIntervalDays = 90;

  /// Normalizes a timestamp to local midnight (date-only) for due comparisons.
  static DateTime dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  /// Computes a season-adjusted watering interval in days, clamped to
  /// `[minIntervalDays, maxIntervalDays]`.
  ///
  /// - [SeasonalRhythm.summer] shortens watering intervals slightly (`0.85x`).
  /// - [SeasonalRhythm.springFall] preserves the base interval (`1.0x`).
  /// - [SeasonalRhythm.monsoonWinter] extends watering intervals slightly (`1.25x`).
  static int suggestedIntervalForSeason(
    int baseIntervalDays,
    SeasonalRhythm rhythm,
  ) {
    final safeBase = baseIntervalDays.clamp(minIntervalDays, maxIntervalDays);
    if (rhythm == SeasonalRhythm.springFall) {
      return safeBase;
    }
    final adjusted = (safeBase * rhythm.wateringFactor).round();
    return adjusted.clamp(minIntervalDays, maxIntervalDays);
  }

  /// Named-parameter helper returning the next watering interval for
  /// [baseIntervalDays] under the active [rhythm].
  static int nextWateringIntervalWithSeason({
    required int baseIntervalDays,
    required SeasonalRhythm rhythm,
  }) {
    return suggestedIntervalForSeason(baseIntervalDays, rhythm);
  }

  /// Delays [current.nextDueAt] by +2 days from today and increments
  /// [AdaptiveScheduleState.snoozeCountCurrentCycle].
  static AdaptiveScheduleState applyStillDamp(
    AdaptiveScheduleState current,
    DateTime now,
  ) {
    return current.copyWith(
      nextDueAt: dateOnly(now).add(const Duration(days: stillDampDelayDays)),
      snoozeCountCurrentCycle: current.snoozeCountCurrentCycle + 1,
    );
  }

  /// Delays [current.nextDueAt] by [days] from today without mutating
  /// the "Still Damp" adaptive snooze counters.
  static AdaptiveScheduleState applySnooze(
    AdaptiveScheduleState current,
    DateTime now, {
    int days = 1,
  }) {
    final safeDays = days < 1 ? 1 : days;
    return current.copyWith(
      nextDueAt: dateOnly(now).add(Duration(days: safeDays)),
    );
  }

  /// Marks the task completed at [now], computes the next due date from
  /// `dateOnly(now) + effectiveIntervalDays`, updates snooze-cycle streak
  /// counters, and indicates when to prompt the user to extend the watering
  /// interval by +1d.
  ///
  /// When [seasonalRhythm] is provided for watering tasks, the next due date
  /// uses [suggestedIntervalForSeason] while preserving the base `intervalDays`.
  static TaskCompletionResult completeTask(
    AdaptiveScheduleState current,
    DateTime now, {
    SeasonalRhythm seasonalRhythm = SeasonalRhythm.springFall,
  }) {
    final safeInterval = current.intervalDays.clamp(
      minIntervalDays,
      maxIntervalDays,
    );

    if (current.taskType != CareTaskType.water) {
      final nextDue = dateOnly(now).add(Duration(days: safeInterval));
      return TaskCompletionResult(
        nextState: current.copyWith(
          intervalDays: safeInterval,
          nextDueAt: nextDue,
          lastCompletedAt: now,
          snoozeCountCurrentCycle: 0,
          consecutiveSnoozeCycles: 0,
        ),
        shouldSuggestIntervalExtension: false,
      );
    }

    final effectiveInterval = suggestedIntervalForSeason(
      safeInterval,
      seasonalRhythm,
    );
    final nextDue = dateOnly(now).add(Duration(days: effectiveInterval));

    final hadStillDampThisCycle = current.snoozeCountCurrentCycle >= 1;
    final newConsecutiveCycles = hadStillDampThisCycle
        ? current.consecutiveSnoozeCycles + 1
        : 0;
    final shouldSuggest =
        current.adaptiveEnabled &&
        (newConsecutiveCycles >= 2 || current.snoozeCountCurrentCycle >= 2) &&
        safeInterval < maxIntervalDays;

    return TaskCompletionResult(
      nextState: current.copyWith(
        intervalDays: safeInterval,
        nextDueAt: nextDue,
        lastCompletedAt: now,
        snoozeCountCurrentCycle: 0,
        consecutiveSnoozeCycles: newConsecutiveCycles,
      ),
      shouldSuggestIntervalExtension: shouldSuggest,
      suggestedIntervalDays: shouldSuggest ? safeInterval + 1 : null,
    );
  }

  /// Applies the user's choice (`Update` vs `Keep`) to an interval extension
  /// prompt and clears the snooze-cycle streak.
  static AdaptiveScheduleState resolveIntervalExtension(
    AdaptiveScheduleState current, {
    required bool accept,
    DateTime? now,
    SeasonalRhythm seasonalRhythm = SeasonalRhythm.springFall,
  }) {
    if (!accept) {
      return current.copyWith(
        snoozeCountCurrentCycle: 0,
        consecutiveSnoozeCycles: 0,
      );
    }

    final newInterval = (current.intervalDays + 1).clamp(
      minIntervalDays,
      maxIntervalDays,
    );
    final effectiveDays = current.taskType == CareTaskType.water
        ? suggestedIntervalForSeason(newInterval, seasonalRhythm)
        : newInterval;
    final anchorDate = current.lastCompletedAt ?? now;
    final updatedNextDue = anchorDate != null
        ? dateOnly(anchorDate).add(Duration(days: effectiveDays))
        : current.nextDueAt.add(const Duration(days: 1));

    return current.copyWith(
      intervalDays: newInterval,
      nextDueAt: updatedNextDue,
      snoozeCountCurrentCycle: 0,
      consecutiveSnoozeCycles: 0,
    );
  }
}
