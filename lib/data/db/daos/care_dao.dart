import 'package:drift/drift.dart';
import 'package:leafia/core/services/adaptive_watering_scheduler.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:leafia/data/db/tables/care_logs.dart';
import 'package:leafia/data/db/tables/care_schedules.dart';
import 'package:leafia/data/db/tables/fertilizers.dart';
import 'package:leafia/data/db/tables/plants.dart';
import 'package:leafia/data/db/tables/spaces.dart';

part 'care_dao.g.dart';

/// Joined representation of a due care task for Today Dashboard.
class DueCareTask {
  const DueCareTask({
    required this.schedule,
    required this.plant,
    required this.space,
    this.fertilizer,
  });

  final CareSchedule schedule;
  final Plant plant;
  final Space space;
  final Fertilizer? fertilizer;
}

/// Joined representation of a care log completed on a given day.
class CompletedCareLogItem {
  const CompletedCareLogItem({
    required this.log,
    required this.plant,
    required this.space,
    this.fertilizer,
  });

  final CareLog log;
  final Plant plant;
  final Space space;
  final Fertilizer? fertilizer;
}

@DriftAccessor(tables: [CareSchedules, CareLogs, Plants, Spaces, Fertilizers])
class CareDao extends DatabaseAccessor<AppDatabase> with _$CareDaoMixin {
  CareDao(super.db);

  Stream<List<CareSchedule>> watchSchedulesForPlant(int plantId) {
    return (select(careSchedules)
          ..where((t) => t.plantId.equals(plantId))
          ..orderBy([(t) => OrderingTerm.asc(t.nextDueAt)]))
        .watch();
  }

  Stream<List<DueCareTask>> watchDueSchedules({int? spaceId, DateTime? asOf}) {
    final reference = asOf ?? DateTime.now();
    final endOfDay = DateTime(
      reference.year,
      reference.month,
      reference.day,
      23,
      59,
      59,
      999,
    );

    final query = select(careSchedules).join([
      innerJoin(plants, plants.id.equalsExp(careSchedules.plantId)),
      innerJoin(spaces, spaces.id.equalsExp(plants.spaceId)),
      leftOuterJoin(
        fertilizers,
        fertilizers.id.equalsExp(careSchedules.fertilizerId),
      ),
    ])
      ..where(careSchedules.isActive.equals(true))
      ..where(careSchedules.nextDueAt.isSmallerOrEqualValue(endOfDay));

    if (spaceId != null) {
      query.where(plants.spaceId.equals(spaceId));
    }

    query.orderBy([
      OrderingTerm.asc(careSchedules.nextDueAt),
      OrderingTerm.asc(plants.nickname),
    ]);

    return query.watch().map((rows) {
      return rows
          .map(
            (row) => DueCareTask(
              schedule: row.readTable(careSchedules),
              plant: row.readTable(plants),
              space: row.readTable(spaces),
              fertilizer: row.readTableOrNull(fertilizers),
            ),
          )
          .toList();
    });
  }

  Stream<List<CompletedCareLogItem>> watchCompletedLogsForDay(DateTime day) {
    final startOfDay = DateTime(day.year, day.month, day.day);
    final startOfNextDay = startOfDay.add(const Duration(days: 1));

    final query = select(careLogs).join([
      innerJoin(plants, plants.id.equalsExp(careLogs.plantId)),
      innerJoin(spaces, spaces.id.equalsExp(plants.spaceId)),
      leftOuterJoin(
        fertilizers,
        fertilizers.id.equalsExp(careLogs.fertilizerId),
      ),
    ])
      ..where(careLogs.action.equalsValue(CareLogAction.completed))
      ..where(careLogs.loggedAt.isBiggerOrEqualValue(startOfDay))
      ..where(careLogs.loggedAt.isSmallerThanValue(startOfNextDay))
      ..orderBy([OrderingTerm.desc(careLogs.loggedAt)]);

    return query.watch().map((rows) {
      return rows
          .map(
            (row) => CompletedCareLogItem(
              log: row.readTable(careLogs),
              plant: row.readTable(plants),
              space: row.readTable(spaces),
              fertilizer: row.readTableOrNull(fertilizers),
            ),
          )
          .toList();
    });
  }

  Future<int> createSchedule(CareSchedulesCompanion entry) {
    return into(careSchedules).insert(entry);
  }

  Future<bool> updateSchedule(CareSchedulesCompanion entry) {
    return update(careSchedules).replace(entry);
  }

  Future<int> deleteSchedule(int scheduleId) {
    return (delete(careSchedules)..where((t) => t.id.equals(scheduleId))).go();
  }

  Future<TaskCompletionResult?> completeScheduleTask(
    int scheduleId, {
    DateTime? now,
    String? dilutionUsed,
    String? notes,
  }) async {
    final timestamp = now ?? DateTime.now();
    return transaction(() async {
      final schedule = await (select(careSchedules)
            ..where((t) => t.id.equals(scheduleId)))
          .getSingleOrNull();
      if (schedule == null) return null;

      return _completeLoadedSchedule(
        schedule,
        timestamp: timestamp,
        dilutionUsed: dilutionUsed,
        notes: notes,
      );
    });
  }

  Future<void> markStillDamp(
    int scheduleId, {
    DateTime? now,
    String? notes,
  }) async {
    final timestamp = now ?? DateTime.now();
    await transaction(() async {
      final schedule = await (select(careSchedules)
            ..where((t) => t.id.equals(scheduleId)))
          .getSingleOrNull();
      if (schedule == null) return;

      final nextState = AdaptiveWateringScheduler.applyStillDamp(
        _toSchedulerState(schedule),
        timestamp,
      );

      await (update(careSchedules)..where((t) => t.id.equals(scheduleId)))
          .write(
        CareSchedulesCompanion(
          nextDueAt: Value(nextState.nextDueAt),
          snoozeCountCurrentCycle: Value(nextState.snoozeCountCurrentCycle),
        ),
      );

      await into(careLogs).insert(
        CareLogsCompanion.insert(
          plantId: schedule.plantId,
          scheduleId: Value(schedule.id),
          taskType: schedule.taskType,
          action: CareLogAction.stillDampSnoozed,
          loggedAt: Value(timestamp),
          notes: Value(notes),
        ),
      );
    });
  }

  Future<void> snoozeSchedule(
    int scheduleId, {
    DateTime? now,
    int days = 1,
    String? notes,
  }) async {
    final timestamp = now ?? DateTime.now();
    await transaction(() async {
      final schedule = await (select(careSchedules)
            ..where((t) => t.id.equals(scheduleId)))
          .getSingleOrNull();
      if (schedule == null) return;

      final nextState = AdaptiveWateringScheduler.applySnooze(
        _toSchedulerState(schedule),
        timestamp,
        days: days,
      );

      await (update(careSchedules)..where((t) => t.id.equals(scheduleId)))
          .write(
        CareSchedulesCompanion(nextDueAt: Value(nextState.nextDueAt)),
      );

      await into(careLogs).insert(
        CareLogsCompanion.insert(
          plantId: schedule.plantId,
          scheduleId: Value(schedule.id),
          taskType: schedule.taskType,
          action: CareLogAction.snoozed,
          loggedAt: Value(timestamp),
          notes: Value(notes),
        ),
      );
    });
  }

  Future<void> applyAdaptiveIntervalExtension(
    int scheduleId, {
    required bool accept,
    DateTime? now,
  }) async {
    final timestamp = now ?? DateTime.now();
    await transaction(() async {
      final schedule = await (select(careSchedules)
            ..where((t) => t.id.equals(scheduleId)))
          .getSingleOrNull();
      if (schedule == null) return;

      final resolved = AdaptiveWateringScheduler.resolveIntervalExtension(
        _toSchedulerState(schedule),
        accept: accept,
        now: timestamp,
      );

      await (update(careSchedules)..where((t) => t.id.equals(scheduleId)))
          .write(
        CareSchedulesCompanion(
          intervalDays: Value(resolved.intervalDays),
          nextDueAt: Value(resolved.nextDueAt),
          snoozeCountCurrentCycle: Value(resolved.snoozeCountCurrentCycle),
          consecutiveSnoozeCycles: Value(resolved.consecutiveSnoozeCycles),
        ),
      );
    });
  }

  Future<List<TaskCompletionResult>> completeZoneTasks(
    int spaceId, {
    DateTime? now,
  }) async {
    final timestamp = now ?? DateTime.now();
    final endOfDay = DateTime(
      timestamp.year,
      timestamp.month,
      timestamp.day,
      23,
      59,
      59,
      999,
    );

    return transaction(() async {
      final query = select(careSchedules).join([
        innerJoin(plants, plants.id.equalsExp(careSchedules.plantId)),
      ])
        ..where(plants.spaceId.equals(spaceId))
        ..where(careSchedules.isActive.equals(true))
        ..where(careSchedules.nextDueAt.isSmallerOrEqualValue(endOfDay));

      final rows = await query.get();
      final results = <TaskCompletionResult>[];
      for (final row in rows) {
        final schedule = row.readTable(careSchedules);
        final result = await _completeLoadedSchedule(
          schedule,
          timestamp: timestamp,
        );
        results.add(result);
      }
      return results;
    });
  }

  Future<TaskCompletionResult> _completeLoadedSchedule(
    CareSchedule schedule, {
    required DateTime timestamp,
    String? dilutionUsed,
    String? notes,
  }) async {
    final completion = AdaptiveWateringScheduler.completeTask(
      _toSchedulerState(schedule),
      timestamp,
    );

    await (update(careSchedules)..where((t) => t.id.equals(schedule.id)))
        .write(
      CareSchedulesCompanion(
        nextDueAt: Value(completion.nextState.nextDueAt),
        lastCompletedAt: Value(completion.nextState.lastCompletedAt),
        snoozeCountCurrentCycle: Value(
          completion.nextState.snoozeCountCurrentCycle,
        ),
        consecutiveSnoozeCycles: Value(
          completion.nextState.consecutiveSnoozeCycles,
        ),
      ),
    );

    await into(careLogs).insert(
      CareLogsCompanion.insert(
        plantId: schedule.plantId,
        scheduleId: Value(schedule.id),
        taskType: schedule.taskType,
        action: CareLogAction.completed,
        loggedAt: Value(timestamp),
        fertilizerId: Value(schedule.fertilizerId),
        dilutionUsed: Value(dilutionUsed),
        notes: Value(notes),
      ),
    );

    return completion;
  }

  AdaptiveScheduleState _toSchedulerState(CareSchedule schedule) {
    return AdaptiveScheduleState(
      taskType: schedule.taskType,
      intervalDays: schedule.intervalDays,
      adaptiveEnabled: schedule.adaptiveEnabled,
      nextDueAt: schedule.nextDueAt,
      lastCompletedAt: schedule.lastCompletedAt,
      snoozeCountCurrentCycle: schedule.snoozeCountCurrentCycle,
      consecutiveSnoozeCycles: schedule.consecutiveSnoozeCycles,
    );
  }
}
