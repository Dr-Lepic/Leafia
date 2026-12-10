import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leafia/core/services/soil_mix_validator.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/db/enums.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  group('Drift AppDatabase & DAOs', () {
    test('foreign keys cascade on plant delete and set null on mix delete', () async {
      final fkResult = await db.customSelect('PRAGMA foreign_keys').getSingle();
      expect(fkResult.data['foreign_keys'], 1);

      final spaceId = await db.spacesDao.createSpace(
        SpacesCompanion.insert(
          name: 'Shaded Veranda',
          lightLevel: LightLevel.brightIndirect,
          airflowNote: const Value('High Airflow'),
        ),
      );

      final mixId = await db.recipesDao.createSoilMix(
        name: 'Chunky Aroid Mix',
        ingredients: const [
          SoilMixIngredientInput(
            ingredientName: 'Coco Peat',
            percentage: 50,
            colorHex: '#C86D51',
          ),
          SoilMixIngredientInput(
            ingredientName: 'Perlite',
            percentage: 50,
            colorHex: '#E3E3DE',
          ),
        ],
      );

      final plantId = await db.plantsDao.createPlant(
        PlantsCompanion.insert(
          spaceId: spaceId,
          soilMixId: Value(mixId),
          nickname: 'Monstera Adansonii',
          speciesName: 'Monstera adansonii',
          potMaterial: PotMaterial.terracotta,
          potSizeInches: const Value(6.0),
          wateringMethod: WateringMethod.topWater,
        ),
      );

      await db.careDao.createSchedule(
        CareSchedulesCompanion.insert(
          plantId: plantId,
          taskType: CareTaskType.water,
          intervalDays: 5,
          nextDueAt: DateTime(2026, 12, 10),
        ),
      );

      await db.plantsDao.addGrowthPhoto(
        GrowthPhotosCompanion.insert(
          plantId: plantId,
          filePath: 'photos/monstera_1.jpg',
        ),
      );

      // Deleting the soil mix cascades its ingredients and sets plant.soilMixId to null.
      await db.recipesDao.deleteSoilMix(mixId);
      final plantAfterMixDelete = await db.plantsDao
          .watchPlantById(plantId)
          .first;
      expect(plantAfterMixDelete?.soilMixId, isNull);
      final mixesAfterDelete = await db.recipesDao
          .watchSoilMixesWithIngredients()
          .first;
      expect(mixesAfterDelete, isEmpty);

      // Deleting the plant cascades care schedules and growth photos.
      await db.plantsDao.deletePlant(plantId);
      final schedules = await db.careDao
          .watchSchedulesForPlant(plantId)
          .first;
      final photos = await db.plantsDao
          .watchGrowthPhotosForPlant(plantId)
          .first;
      expect(schedules, isEmpty);
      expect(photos, isEmpty);
    });

    test('CareDao Still Damp + 2-cycle adaptive suggestion + zone batch', () async {
      final spaceId = await db.spacesDao.createSpace(
        SpacesCompanion.insert(
          name: 'Shaded Veranda',
          lightLevel: LightLevel.brightIndirect,
        ),
      );

      final plantA = await db.plantsDao.createPlant(
        PlantsCompanion.insert(
          spaceId: spaceId,
          nickname: 'Monstera Adansonii',
          speciesName: 'Monstera adansonii',
          potMaterial: PotMaterial.terracotta,
          wateringMethod: WateringMethod.topWater,
        ),
      );

      final plantB = await db.plantsDao.createPlant(
        PlantsCompanion.insert(
          spaceId: spaceId,
          nickname: 'Peace Lily',
          speciesName: 'Spathiphyllum',
          potMaterial: PotMaterial.ceramic,
          wateringMethod: WateringMethod.topWater,
        ),
      );

      final scheduleA = await db.careDao.createSchedule(
        CareSchedulesCompanion.insert(
          plantId: plantA,
          taskType: CareTaskType.water,
          intervalDays: 5,
          nextDueAt: DateTime(2026, 12, 10),
        ),
      );

      await db.careDao.createSchedule(
        CareSchedulesCompanion.insert(
          plantId: plantB,
          taskType: CareTaskType.rotate,
          intervalDays: 14,
          nextDueAt: DateTime(2026, 12, 10),
        ),
      );

      final dueOnDec10 = await db.careDao
          .watchDueSchedules(spaceId: spaceId, asOf: DateTime(2026, 12, 10))
          .first;
      expect(dueOnDec10.length, 2);

      // Still Damp delays scheduleA to Dec 12.
      await db.careDao.markStillDamp(
        scheduleA,
        now: DateTime(2026, 12, 10, 9, 0),
      );
      final afterSnooze = await db.careDao
          .watchSchedulesForPlant(plantA)
          .first;
      expect(afterSnooze.single.nextDueAt, DateTime(2026, 12, 12));
      expect(afterSnooze.single.snoozeCountCurrentCycle, 1);

      // Complete Cycle 1 on Dec 12 -> streak = 1, no suggestion yet.
      final res1 = await db.careDao.completeScheduleTask(
        scheduleA,
        now: DateTime(2026, 12, 12, 9, 0),
      );
      expect(res1?.shouldSuggestIntervalExtension, isFalse);

      // Cycle 2: Still Damp on Dec 17, then complete on Dec 19 -> suggests 6d.
      await db.careDao.markStillDamp(
        scheduleA,
        now: DateTime(2026, 12, 17, 9, 0),
      );
      final res2 = await db.careDao.completeScheduleTask(
        scheduleA,
        now: DateTime(2026, 12, 19, 9, 0),
      );
      expect(res2?.shouldSuggestIntervalExtension, isTrue);
      expect(res2?.suggestedIntervalDays, 6);

      // Accept extension.
      await db.careDao.applyAdaptiveIntervalExtension(
        scheduleA,
        accept: true,
        now: DateTime(2026, 12, 19, 9, 0),
      );
      final updatedScheduleA = await db.careDao
          .watchSchedulesForPlant(plantA)
          .first;
      expect(updatedScheduleA.single.intervalDays, 6);
      expect(updatedScheduleA.single.consecutiveSnoozeCycles, 0);

      // Batch zone log for remaining due task (Peace Lily rotate).
      final zoneResults = await db.careDao.completeZoneTasks(
        spaceId,
        now: DateTime(2026, 12, 10, 10, 0),
      );
      expect(zoneResults.length, 1);
      final completedDec10 = await db.careDao
          .watchCompletedLogsForDay(DateTime(2026, 12, 10))
          .first;
      expect(completedDec10.length, 1);
    });

    test('RecipesDao rejects invalid soil mix without orphan rows', () async {
      await expectLater(
        () => db.recipesDao.createSoilMix(
          name: 'Invalid Mix',
          ingredients: const [
            SoilMixIngredientInput(
              ingredientName: 'Coco Peat',
              percentage: 60,
              colorHex: '#C86D51',
            ),
          ],
        ),
        throwsA(isA<SoilMixValidationException>()),
      );

      final mixes = await db.recipesDao.watchSoilMixesWithIngredients().first;
      expect(mixes, isEmpty);
    });
  });
}
