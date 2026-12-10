import 'package:flutter_test/flutter_test.dart';
import 'package:leafia/core/services/adaptive_watering_scheduler.dart';
import 'package:leafia/data/db/enums.dart';

void main() {
  group('AdaptiveWateringScheduler', () {
    final baseDate = DateTime(2026, 12, 10, 9, 30);

    AdaptiveScheduleState makeWaterState({
      int intervalDays = 5,
      bool adaptiveEnabled = true,
      DateTime? nextDueAt,
      DateTime? lastCompletedAt,
      int snoozeCountCurrentCycle = 0,
      int consecutiveSnoozeCycles = 0,
    }) {
      return AdaptiveScheduleState(
        taskType: CareTaskType.water,
        intervalDays: intervalDays,
        adaptiveEnabled: adaptiveEnabled,
        nextDueAt: nextDueAt ?? DateTime(2026, 12, 10),
        lastCompletedAt: lastCompletedAt,
        snoozeCountCurrentCycle: snoozeCountCurrentCycle,
        consecutiveSnoozeCycles: consecutiveSnoozeCycles,
      );
    }

    test('Still Damp delays nextDueAt by +2 days and increments cycle count', () {
      final initial = makeWaterState();
      final snoozed = AdaptiveWateringScheduler.applyStillDamp(
        initial,
        baseDate,
      );

      expect(snoozed.nextDueAt, DateTime(2026, 12, 12));
      expect(snoozed.snoozeCountCurrentCycle, 1);
      expect(snoozed.consecutiveSnoozeCycles, 0);
      expect(snoozed.intervalDays, 5);
    });

    test('Completing without snooze resets streak and suggests nothing', () {
      final initial = makeWaterState(consecutiveSnoozeCycles: 1);
      final result = AdaptiveWateringScheduler.completeTask(initial, baseDate);

      expect(result.nextState.nextDueAt, DateTime(2026, 12, 15));
      expect(result.nextState.lastCompletedAt, baseDate);
      expect(result.nextState.snoozeCountCurrentCycle, 0);
      expect(result.nextState.consecutiveSnoozeCycles, 0);
      expect(result.shouldSuggestIntervalExtension, isFalse);
      expect(result.suggestedIntervalDays, isNull);
    });

    test('1 snooze in cycle 1 increments streak but does not suggest yet', () {
      final snoozed = AdaptiveWateringScheduler.applyStillDamp(
        makeWaterState(),
        baseDate,
      );
      final waterDay = DateTime(2026, 12, 12, 8, 0);
      final result = AdaptiveWateringScheduler.completeTask(snoozed, waterDay);

      expect(result.nextState.snoozeCountCurrentCycle, 0);
      expect(result.nextState.consecutiveSnoozeCycles, 1);
      expect(result.shouldSuggestIntervalExtension, isFalse);
    });

    test('1 snooze across 2 consecutive cycles suggests interval + 1', () {
      // Cycle 1: Still Damp once, then water.
      final cycle1Snoozed = AdaptiveWateringScheduler.applyStillDamp(
        makeWaterState(intervalDays: 5),
        baseDate,
      );
      final cycle1Done = AdaptiveWateringScheduler.completeTask(
        cycle1Snoozed,
        DateTime(2026, 12, 12, 8, 0),
      );
      expect(cycle1Done.shouldSuggestIntervalExtension, isFalse);
      expect(cycle1Done.nextState.consecutiveSnoozeCycles, 1);

      // Cycle 2: Still Damp once again, then water.
      final cycle2Snoozed = AdaptiveWateringScheduler.applyStillDamp(
        cycle1Done.nextState,
        DateTime(2026, 12, 17, 9, 0),
      );
      final cycle2Done = AdaptiveWateringScheduler.completeTask(
        cycle2Snoozed,
        DateTime(2026, 12, 19, 9, 0),
      );

      expect(cycle2Done.nextState.consecutiveSnoozeCycles, 2);
      expect(cycle2Done.shouldSuggestIntervalExtension, isTrue);
      expect(cycle2Done.suggestedIntervalDays, 6);
    });

    test('>= 2 snoozes in a single cycle suggests extension immediately', () {
      var state = makeWaterState(intervalDays: 6);
      state = AdaptiveWateringScheduler.applyStillDamp(
        state,
        DateTime(2026, 12, 10, 9, 0),
      );
      state = AdaptiveWateringScheduler.applyStillDamp(
        state,
        DateTime(2026, 12, 12, 9, 0),
      );
      expect(state.snoozeCountCurrentCycle, 2);

      final result = AdaptiveWateringScheduler.completeTask(
        state,
        DateTime(2026, 12, 14, 9, 0),
      );

      expect(result.shouldSuggestIntervalExtension, isTrue);
      expect(result.suggestedIntervalDays, 7);
    });

    test('Clean watering between snoozed cycles resets streak', () {
      final cycle1Snoozed = AdaptiveWateringScheduler.applyStillDamp(
        makeWaterState(),
        baseDate,
      );
      final cycle1Done = AdaptiveWateringScheduler.completeTask(
        cycle1Snoozed,
        DateTime(2026, 12, 12, 9, 0),
      );
      expect(cycle1Done.nextState.consecutiveSnoozeCycles, 1);

      // Cycle 2: watered cleanly with no Still Damp.
      final cycle2Done = AdaptiveWateringScheduler.completeTask(
        cycle1Done.nextState,
        DateTime(2026, 12, 17, 9, 0),
      );
      expect(cycle2Done.nextState.consecutiveSnoozeCycles, 0);
      expect(cycle2Done.shouldSuggestIntervalExtension, isFalse);

      // Cycle 3: Still Damp once -> streak is back at 1, no false suggestion.
      final cycle3Snoozed = AdaptiveWateringScheduler.applyStillDamp(
        cycle2Done.nextState,
        DateTime(2026, 12, 22, 9, 0),
      );
      final cycle3Done = AdaptiveWateringScheduler.completeTask(
        cycle3Snoozed,
        DateTime(2026, 12, 24, 9, 0),
      );
      expect(cycle3Done.nextState.consecutiveSnoozeCycles, 1);
      expect(cycle3Done.shouldSuggestIntervalExtension, isFalse);
    });

    test('adaptiveEnabled == false never suggests extension', () {
      var state = makeWaterState(adaptiveEnabled: false);
      state = AdaptiveWateringScheduler.applyStillDamp(state, baseDate);
      state = AdaptiveWateringScheduler.applyStillDamp(
        state,
        baseDate.add(const Duration(days: 2)),
      );

      final result = AdaptiveWateringScheduler.completeTask(
        state,
        baseDate.add(const Duration(days: 4)),
      );
      expect(result.shouldSuggestIntervalExtension, isFalse);
      expect(result.suggestedIntervalDays, isNull);
    });

    test('Non-water tasks never trigger watering interval extension', () {
      final rotateState = AdaptiveScheduleState(
        taskType: CareTaskType.rotate,
        intervalDays: 14,
        adaptiveEnabled: true,
        nextDueAt: baseDate,
        snoozeCountCurrentCycle: 3,
        consecutiveSnoozeCycles: 3,
      );

      final result = AdaptiveWateringScheduler.completeTask(
        rotateState,
        baseDate,
      );
      expect(result.shouldSuggestIntervalExtension, isFalse);
      expect(result.nextState.consecutiveSnoozeCycles, 0);
    });

    test('Accepting extension increments interval, shifts nextDueAt, resets', () {
      final completed = AdaptiveWateringScheduler.completeTask(
        makeWaterState(
          intervalDays: 5,
          snoozeCountCurrentCycle: 2,
          consecutiveSnoozeCycles: 1,
        ),
        baseDate,
      );

      final updated = AdaptiveWateringScheduler.resolveIntervalExtension(
        completed.nextState,
        accept: true,
        now: baseDate,
      );

      expect(updated.intervalDays, 6);
      expect(updated.nextDueAt, DateTime(2026, 12, 16));
      expect(updated.consecutiveSnoozeCycles, 0);
      expect(updated.snoozeCountCurrentCycle, 0);
    });

    test('Declining extension keeps interval and clears streak', () {
      final completed = AdaptiveWateringScheduler.completeTask(
        makeWaterState(
          intervalDays: 5,
          snoozeCountCurrentCycle: 2,
          consecutiveSnoozeCycles: 1,
        ),
        baseDate,
      );

      final kept = AdaptiveWateringScheduler.resolveIntervalExtension(
        completed.nextState,
        accept: false,
        now: baseDate,
      );

      expect(kept.intervalDays, 5);
      expect(kept.nextDueAt, DateTime(2026, 12, 15));
      expect(kept.consecutiveSnoozeCycles, 0);
      expect(kept.snoozeCountCurrentCycle, 0);
    });
  });
}
