import 'package:drift/drift.dart';
import 'package:leafia/core/services/adaptive_watering_scheduler.dart';
import 'package:leafia/core/services/soil_mix_validator.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/db/enums.dart';

/// Optional developer/onboarding sample garden matching the Stitch Today Dashboard.
abstract final class DemoSeed {
  /// Populates starter spaces, mixes, plants, 3 due tasks, and 2 completed logs
  /// when the database has no spaces yet. Returns `true` if seeded, `false` if skipped.
  static Future<bool> seedSampleData(AppDatabase db, {DateTime? now}) async {
    final existingSpaces = await (db.select(db.spaces)..limit(1)).get();
    if (existingSpaces.isNotEmpty) return false;

    final timestamp = now ?? DateTime.now();
    final today = AdaptiveWateringScheduler.dateOnly(timestamp);

    await db.transaction(() async {

    final verandaId = await db.spacesDao.createSpace(
      SpacesCompanion.insert(
        name: 'Shaded Veranda',
        lightLevel: LightLevel.brightIndirect,
        airflowNote: const Value('High Airflow'),
        sortOrder: const Value(0),
      ),
    );
    final livingRoomId = await db.spacesDao.createSpace(
      SpacesCompanion.insert(
        name: 'Living Room',
        lightLevel: LightLevel.mediumIndirect,
        airflowNote: const Value('Calm Indoor'),
        sortOrder: const Value(1),
      ),
    );
    await db.spacesDao.createSpace(
      SpacesCompanion.insert(
        name: 'Study Desk',
        lightLevel: LightLevel.low,
        airflowNote: const Value('AC Room'),
        sortOrder: const Value(2),
      ),
    );
    final brightWindowId = await db.spacesDao.createSpace(
      SpacesCompanion.insert(
        name: 'Bright Window',
        lightLevel: LightLevel.partialDirect,
        airflowNote: const Value('Morning Sun'),
        sortOrder: const Value(3),
      ),
    );

    final aroidMixId = await db.recipesDao.createSoilMix(
      name: 'Chunky Aroid Mix',
      notes: 'Airy blend for tropical foliage.',
      ingredients: const [
        SoilMixIngredientInput(
          ingredientName: 'Coco Peat',
          percentage: 40,
          colorHex: '#C86D51',
        ),
        SoilMixIngredientInput(
          ingredientName: 'Vermicompost',
          percentage: 25,
          colorHex: '#2D5A43',
        ),
        SoilMixIngredientInput(
          ingredientName: 'Wood Charcoal',
          percentage: 20,
          colorHex: '#1B1C19',
        ),
        SoilMixIngredientInput(
          ingredientName: 'Coarse Sand',
          percentage: 15,
          colorHex: '#E09624',
        ),
      ],
    );

    await db.recipesDao.createSoilMix(
      name: 'Succulent & Desert Mix',
      notes: 'Fast-draining mineral blend.',
      ingredients: const [
        SoilMixIngredientInput(
          ingredientName: 'Coarse Sand',
          percentage: 50,
          colorHex: '#E09624',
        ),
        SoilMixIngredientInput(
          ingredientName: 'Garden Soil',
          percentage: 25,
          colorHex: '#C86D51',
        ),
        SoilMixIngredientInput(
          ingredientName: 'Vermicompost',
          percentage: 15,
          colorHex: '#2D5A43',
        ),
        SoilMixIngredientInput(
          ingredientName: 'Charcoal',
          percentage: 10,
          colorHex: '#1B1C19',
        ),
      ],
    );

    final npkId = await db.recipesDao.createFertilizer(
      FertilizersCompanion.insert(
        name: 'NPK 12-16-22',
        npkRatio: const Value('12-16-22'),
        defaultDilution: const Value('1.5g/L'),
      ),
    );

    await db.recipesDao.createFertilizer(
      FertilizersCompanion.insert(
        name: 'Liquid Humus 15%',
        defaultDilution: const Value('5ml/L'),
        notes: const Value('Organic root & soil booster'),
      ),
    );

    final monsteraId = await db.plantsDao.createPlant(
      PlantsCompanion.insert(
        spaceId: verandaId,
        soilMixId: Value(aroidMixId),
        nickname: 'Monstera Adansonii',
        speciesName: 'Swiss Cheese Vine',
        potMaterial: PotMaterial.terracotta,
        potSizeInches: const Value(6.0),
        wateringMethod: WateringMethod.topWater,
        petSafe: const Value(false),
        status: const Value(PlantStatus.thriving),
      ),
    );

    final peaceLilyId = await db.plantsDao.createPlant(
      PlantsCompanion.insert(
        spaceId: verandaId,
        soilMixId: Value(aroidMixId),
        nickname: 'Peace Lily',
        speciesName: 'Spathiphyllum wallisii',
        potMaterial: PotMaterial.ceramic,
        potSizeInches: const Value(8.0),
        wateringMethod: WateringMethod.topWater,
        petSafe: const Value(false),
        status: const Value(PlantStatus.thirsty),
      ),
    );

    final calatheaId = await db.plantsDao.createPlant(
      PlantsCompanion.insert(
        spaceId: verandaId,
        soilMixId: Value(aroidMixId),
        nickname: 'Pinstripe Calathea',
        speciesName: 'Calathea ornata',
        potMaterial: PotMaterial.nursery,
        potSizeInches: const Value(5.0),
        wateringMethod: WateringMethod.topWater,
        petSafe: const Value(true),
        status: const Value(PlantStatus.thriving),
      ),
    );

    final pothosId = await db.plantsDao.createPlant(
      PlantsCompanion.insert(
        spaceId: livingRoomId,
        soilMixId: Value(aroidMixId),
        nickname: 'Golden Pothos',
        speciesName: 'Epipremnum aureum',
        potMaterial: PotMaterial.terracotta,
        potSizeInches: const Value(6.0),
        wateringMethod: WateringMethod.topWater,
        petSafe: const Value(false),
        status: const Value(PlantStatus.thriving),
      ),
    );

    final spiderPlantId = await db.plantsDao.createPlant(
      PlantsCompanion.insert(
        spaceId: brightWindowId,
        soilMixId: Value(aroidMixId),
        nickname: 'Spider Plant',
        speciesName: 'Chlorophytum comosum',
        potMaterial: PotMaterial.ceramic,
        potSizeInches: const Value(5.0),
        wateringMethod: WateringMethod.topWater,
        petSafe: const Value(true),
        status: const Value(PlantStatus.thriving),
      ),
    );

    // 3 due tasks in Shaded Veranda (triggers Batch Zone Banner).
    await db.careDao.createSchedule(
      CareSchedulesCompanion.insert(
        plantId: monsteraId,
        taskType: CareTaskType.water,
        intervalDays: 5,
        nextDueAt: today,
      ),
    );
    await db.careDao.createSchedule(
      CareSchedulesCompanion.insert(
        plantId: peaceLilyId,
        taskType: CareTaskType.rotate,
        intervalDays: 14,
        adaptiveEnabled: const Value(false),
        nextDueAt: today,
      ),
    );
    await db.careDao.createSchedule(
      CareSchedulesCompanion.insert(
        plantId: calatheaId,
        taskType: CareTaskType.fertilize,
        intervalDays: 21,
        adaptiveEnabled: const Value(false),
        fertilizerId: Value(npkId),
        nextDueAt: today,
      ),
    );

    // 2 tasks completed earlier today (populates Completed Today accordion & progress pill).
    final pothosWaterId = await db.careDao.createSchedule(
      CareSchedulesCompanion.insert(
        plantId: pothosId,
        taskType: CareTaskType.water,
        intervalDays: 6,
        nextDueAt: today,
      ),
    );
    await db.careDao.completeScheduleTaskWithReceipt(
      pothosWaterId,
      now: DateTime(today.year, today.month, today.day, 8, 15),
    );

    final spiderRotateId = await db.careDao.createSchedule(
      CareSchedulesCompanion.insert(
        plantId: spiderPlantId,
        taskType: CareTaskType.rotate,
        intervalDays: 14,
        adaptiveEnabled: const Value(false),
        nextDueAt: today,
      ),
    );
    await db.careDao.completeScheduleTaskWithReceipt(
      spiderRotateId,
      now: DateTime(today.year, today.month, today.day, 8, 20),
    );

    // 1 historical completed feeding log 5 days ago (kept off today's date so
    // Completed Today count remains 2).
    await db.into(db.careLogs).insert(
      CareLogsCompanion.insert(
        plantId: monsteraId,
        taskType: CareTaskType.fertilize,
        action: CareLogAction.completed,
        loggedAt: Value(today.subtract(const Duration(days: 5))),
        fertilizerId: Value(npkId),
        notes: const Value('1.5g/L full feed'),
      ),
    );

    // 3 starter propagations across water and sphagnum moss stages.
    await db.propagationsDao.createPropagation(
      PropagationsCompanion.insert(
        parentPlantId: Value(pothosId),
        name: 'Golden Pothos Cutting',
        speciesName: const Value('Epipremnum aureum'),
        medium: PropagationMedium.water,
        containerNote: const Value('Glass Tube'),
        stage: const Value(PropagationStage.rooting),
        startedAt: Value(today.subtract(const Duration(days: 14))),
        waterRefreshIntervalDays: const Value(5),
        nextWaterRefreshAt: Value(today),
        notes: const Value(
          'Root buds visible at 1cm. Keep out of direct sun.',
        ),
      ),
    );
    await db.propagationsDao.createPropagation(
      PropagationsCompanion.insert(
        parentPlantId: Value(monsteraId),
        name: 'Monstera Node',
        speciesName: const Value('Monstera adansonii'),
        medium: PropagationMedium.sphagnumMoss,
        containerNote: const Value('Prop Box'),
        stage: const Value(PropagationStage.rooting),
        startedAt: Value(today.subtract(const Duration(days: 22))),
        notes: const Value('Aerial node active; sphagnum evenly damp.'),
      ),
    );
    await db.propagationsDao.createPropagation(
      PropagationsCompanion.insert(
        parentPlantId: Value(spiderPlantId),
        name: 'Spider Plant Baby',
        speciesName: const Value('Chlorophytum comosum'),
        medium: PropagationMedium.water,
        containerNote: const Value('Mini Jar'),
        stage: const Value(PropagationStage.rooted),
        startedAt: Value(today.subtract(const Duration(days: 31))),
        notes: const Value('Secondary roots > 4cm — ready to pot.'),
      ),
    );
    });

    return true;
  }
}
