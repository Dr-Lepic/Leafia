import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:leafia/data/seed/demo_seed.dart';

void main() {
  late AppDatabase db;
  final testDay = DateTime(2026, 12, 10, 9, 30);

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  group('CareDao transactional undo & DemoSeed', () {
    test(
      'completeScheduleTaskWithReceipt + undoCompletedTasks restores exact schedule state',
      () async {
        final spaceId = await db.spacesDao.createSpace(
          SpacesCompanion.insert(
            name: 'Veranda',
            lightLevel: LightLevel.brightIndirect,
          ),
        );
        final plantId = await db.plantsDao.createPlant(
          PlantsCompanion.insert(
            spaceId: spaceId,
            nickname: 'Monstera',
            speciesName: 'Monstera adansonii',
            potMaterial: PotMaterial.terracotta,
            wateringMethod: WateringMethod.topWater,
          ),
        );
        final scheduleId = await db.careDao.createSchedule(
          CareSchedulesCompanion.insert(
            plantId: plantId,
            taskType: CareTaskType.water,
            intervalDays: 5,
            nextDueAt: DateTime(2026, 12, 10),
            snoozeCountCurrentCycle: const Value(1),
            consecutiveSnoozeCycles: const Value(1),
          ),
        );

        final receipt = await db.careDao.completeScheduleTaskWithReceipt(
          scheduleId,
          now: testDay,
        );
        expect(receipt, isNotNull);
        expect(receipt!.completion.shouldSuggestIntervalExtension, isTrue);

        final logsAfterComplete = await db.careDao
            .watchCompletedLogsForDay(testDay)
            .first;
        expect(logsAfterComplete.length, 1);

        await db.careDao.undoCompletedTasks([receipt.undoSnapshot]);

        final restored = (await db.careDao
                .watchSchedulesForPlant(plantId)
                .first)
            .single;
        expect(restored.nextDueAt, DateTime(2026, 12, 10));
        expect(restored.lastCompletedAt, isNull);
        expect(restored.snoozeCountCurrentCycle, 1);
        expect(restored.consecutiveSnoozeCycles, 1);

        final logsAfterUndo = await db.careDao
            .watchCompletedLogsForDay(testDay)
            .first;
        expect(logsAfterUndo, isEmpty);
      },
    );

    test(
      'completeZoneTasksWithReceipts + undoCompletedTasks rolls back entire batch',
      () async {
        await DemoSeed.seedSampleData(db, now: testDay);
        final spaces = await db.spacesDao.watchAllSpaces().first;
        final veranda = spaces.firstWhere((s) => s.name == 'Shaded Veranda');

        final dueBefore = await db.careDao
            .watchDueSchedules(spaceId: veranda.id, asOf: testDay)
            .first;
        expect(dueBefore.length, 3);

        final receipts = await db.careDao.completeZoneTasksWithReceipts(
          veranda.id,
          now: testDay,
        );
        expect(receipts.length, 3);

        final dueAfterBatch = await db.careDao
            .watchDueSchedules(spaceId: veranda.id, asOf: testDay)
            .first;
        expect(dueAfterBatch, isEmpty);

        await db.careDao.undoCompletedTasks(
          receipts.map((r) => r.undoSnapshot).toList(),
        );

        final dueAfterUndo = await db.careDao
            .watchDueSchedules(spaceId: veranda.id, asOf: testDay)
            .first;
        expect(dueAfterUndo.length, 3);
      },
    );

    test(
      'undoCompletedLogById deletes log and makes schedule due today again',
      () async {
        await DemoSeed.seedSampleData(db, now: testDay);
        final completedBefore = await db.careDao
            .watchCompletedLogsForDay(testDay)
            .first;
        expect(completedBefore.length, 2);

        final targetLog = completedBefore.first;
        await db.careDao.undoCompletedLogById(targetLog.log.id, now: testDay);

        final completedAfter = await db.careDao
            .watchCompletedLogsForDay(testDay)
            .first;
        expect(completedAfter.length, 1);

        final dueAll = await db.careDao.watchDueSchedules(asOf: testDay).first;
        expect(dueAll.length, 4);
      },
    );

    test(
      'DemoSeed.seedSampleData creates Stitch sample data and is idempotent',
      () async {
        final firstSeed = await DemoSeed.seedSampleData(db, now: testDay);
        expect(firstSeed, isTrue);

        final secondSeed = await DemoSeed.seedSampleData(db, now: testDay);
        expect(secondSeed, isFalse);

        final spaces = await db.spacesDao.watchAllSpaces().first;
        final plants = await db.plantsDao.watchAllPlants().first;
        final due = await db.careDao.watchDueSchedules(asOf: testDay).first;
        final completed = await db.careDao
            .watchCompletedLogsForDay(testDay)
            .first;

        expect(spaces.length, 4);
        expect(plants.length, 5);
        expect(due.length, 3);
        expect(completed.length, 2);
      },
    );
  });
}
