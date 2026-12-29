import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:leafia/core/services/adaptive_watering_scheduler.dart';
import 'package:leafia/core/services/soil_mix_validator.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Exact SQLite primary-key IDs created by [DemoSeed.seedSampleData], persisted
/// locally so [DemoSeed.clearDemoData] removes only sample rows while keeping
/// every record created by the user untouched.
@immutable
class DemoSeedManifest {
  const DemoSeedManifest({
    required this.plantIds,
    required this.spaceIds,
    required this.soilMixIds,
    required this.fertilizerIds,
    required this.propagationIds,
  });

  final List<int> plantIds;
  final List<int> spaceIds;
  final List<int> soilMixIds;
  final List<int> fertilizerIds;
  final List<int> propagationIds;

  bool get isEmpty =>
      plantIds.isEmpty &&
      spaceIds.isEmpty &&
      soilMixIds.isEmpty &&
      fertilizerIds.isEmpty &&
      propagationIds.isEmpty;

  Map<String, Object?> toJson() => <String, Object?>{
    'plantIds': plantIds,
    'spaceIds': spaceIds,
    'soilMixIds': soilMixIds,
    'fertilizerIds': fertilizerIds,
    'propagationIds': propagationIds,
  };

  static DemoSeedManifest? tryFromJson(Object? raw) {
    if (raw is! Map<String, dynamic>) return null;
    List<int> parseIds(String key) {
      final list = raw[key];
      if (list is! List) return const <int>[];
      return list.whereType<num>().map((n) => n.toInt()).toList(growable: false);
    }

    final manifest = DemoSeedManifest(
      plantIds: parseIds('plantIds'),
      spaceIds: parseIds('spaceIds'),
      soilMixIds: parseIds('soilMixIds'),
      fertilizerIds: parseIds('fertilizerIds'),
      propagationIds: parseIds('propagationIds'),
    );
    return manifest.isEmpty ? null : manifest;
  }
}

/// Live inspection summary of how many tracked demo items still exist in the DB.
@immutable
class DemoDataStatus {
  const DemoDataStatus({
    required this.hasDemoData,
    this.demoPlantCount = 0,
    this.demoPropagationCount = 0,
    this.demoSpaceCount = 0,
    this.demoSoilMixCount = 0,
    this.demoFertilizerCount = 0,
    this.userPlantCount = 0,
  });

  static const DemoDataStatus none = DemoDataStatus(hasDemoData: false);

  final bool hasDemoData;
  final int demoPlantCount;
  final int demoPropagationCount;
  final int demoSpaceCount;
  final int demoSoilMixCount;
  final int demoFertilizerCount;
  final int userPlantCount;

  int get totalDemoItems =>
      demoPlantCount +
      demoPropagationCount +
      demoSpaceCount +
      demoSoilMixCount +
      demoFertilizerCount;

  /// Concise summary line for Settings (e.g., `5 plants · 3 cuttings · 4 spaces`).
  String get summaryLabel {
    final parts = <String>[];
    if (demoPlantCount > 0) {
      parts.add('$demoPlantCount ${demoPlantCount == 1 ? 'plant' : 'plants'}');
    }
    if (demoPropagationCount > 0) {
      parts.add(
        '$demoPropagationCount ${demoPropagationCount == 1 ? 'cutting' : 'cuttings'}',
      );
    }
    if (demoSpaceCount > 0) {
      parts.add('$demoSpaceCount ${demoSpaceCount == 1 ? 'space' : 'spaces'}');
    }
    final recipes = demoSoilMixCount + demoFertilizerCount;
    if (recipes > 0) {
      parts.add('$recipes ${recipes == 1 ? 'recipe' : 'recipes'}');
    }
    if (parts.isEmpty) return 'Sample garden loaded';
    return parts.join(' · ');
  }
}

/// Summary returned after selectively clearing demo data.
@immutable
class DemoClearResult {
  const DemoClearResult({
    this.removedPlants = 0,
    this.removedPropagations = 0,
    this.removedSpaces = 0,
    this.removedSoilMixes = 0,
    this.removedFertilizers = 0,
    this.preservedUserPlants = 0,
    this.preservedSharedSpaces = 0,
  });

  final int removedPlants;
  final int removedPropagations;
  final int removedSpaces;
  final int removedSoilMixes;
  final int removedFertilizers;
  final int preservedUserPlants;
  final int preservedSharedSpaces;

  int get totalRemoved =>
      removedPlants +
      removedPropagations +
      removedSpaces +
      removedSoilMixes +
      removedFertilizers;
}

/// Optional developer/onboarding sample garden matching the Stitch Today Dashboard.
abstract final class DemoSeed {
  static const String manifestPrefsKey = 'leafia_demo_seed_manifest_v1';

  static const Duration _prefsTimeout = Duration(milliseconds: 400);

  /// Loads the persisted [DemoSeedManifest], or `null` if no demo seed is active.
  static Future<DemoSeedManifest?> loadManifest() async {
    try {
      final prefs = await SharedPreferences.getInstance().timeout(
        _prefsTimeout,
      );
      final raw = prefs.getString(manifestPrefsKey);
      if (raw == null || raw.isEmpty) return null;
      return DemoSeedManifest.tryFromJson(jsonDecode(raw));
    } catch (_) {
      return null;
    }
  }

  static Future<void> _saveManifest(DemoSeedManifest manifest) async {
    try {
      final prefs = await SharedPreferences.getInstance().timeout(
        _prefsTimeout,
      );
      await prefs.setString(manifestPrefsKey, jsonEncode(manifest.toJson()));
    } catch (_) {
      // Safe no-op in pure unit tests without a SharedPreferences binding.
    }
  }

  /// Clears any saved demo manifest entry without touching database rows.
  static Future<void> clearSavedManifest() async {
    try {
      final prefs = await SharedPreferences.getInstance().timeout(
        _prefsTimeout,
      );
      await prefs.remove(manifestPrefsKey);
    } catch (_) {
      // Safe no-op in pure unit tests without a SharedPreferences binding.
    }
  }

  /// Populates starter spaces, mixes, plants, 3 due tasks, and 2 completed logs
  /// when the database has no spaces yet. Returns `true` if seeded, `false` if skipped.
  static Future<bool> seedSampleData(AppDatabase db, {DateTime? now}) async {
    final existingSpaces = await (db.select(db.spaces)..limit(1)).get();
    if (existingSpaces.isNotEmpty) return false;

    final timestamp = now ?? DateTime.now();
    final today = AdaptiveWateringScheduler.dateOnly(timestamp);

    late final DemoSeedManifest manifest;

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
      final studyDeskId = await db.spacesDao.createSpace(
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

      final succulentMixId = await db.recipesDao.createSoilMix(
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

      final humusId = await db.recipesDao.createFertilizer(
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
      final pothosCuttingId = await db.propagationsDao.createPropagation(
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
      final monsteraNodeId = await db.propagationsDao.createPropagation(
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
      final spiderBabyId = await db.propagationsDao.createPropagation(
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

      manifest = DemoSeedManifest(
        plantIds: <int>[
          monsteraId,
          peaceLilyId,
          calatheaId,
          pothosId,
          spiderPlantId,
        ],
        spaceIds: <int>[verandaId, livingRoomId, studyDeskId, brightWindowId],
        soilMixIds: <int>[aroidMixId, succulentMixId],
        fertilizerIds: <int>[npkId, humusId],
        propagationIds: <int>[pothosCuttingId, monsteraNodeId, spiderBabyId],
      );
    });

    await _saveManifest(manifest);
    return true;
  }

  /// Inspects [db] against the saved [DemoSeedManifest] to determine whether
  /// any tracked sample items are still present.
  static Future<DemoDataStatus> inspectActiveDemoData(AppDatabase db) async {
    final manifest = await loadManifest();
    if (manifest == null || manifest.isEmpty) {
      return DemoDataStatus.none;
    }

    final allPlants = await db.select(db.plants).get();
    final demoPlantIdSet = manifest.plantIds.toSet();
    final demoPlantCount = allPlants
        .where((plant) => demoPlantIdSet.contains(plant.id))
        .length;
    final userPlantCount = allPlants.length - demoPlantCount;

    final demoPropagationCount = manifest.propagationIds.isEmpty
        ? 0
        : (await (db.select(db.propagations)
                  ..where((t) => t.id.isIn(manifest.propagationIds)))
                .get())
            .length;
    final demoSpaceCount = manifest.spaceIds.isEmpty
        ? 0
        : (await (db.select(db.spaces)
                  ..where((t) => t.id.isIn(manifest.spaceIds)))
                .get())
            .length;
    final demoSoilMixCount = manifest.soilMixIds.isEmpty
        ? 0
        : (await (db.select(db.soilMixes)
                  ..where((t) => t.id.isIn(manifest.soilMixIds)))
                .get())
            .length;
    final demoFertilizerCount = manifest.fertilizerIds.isEmpty
        ? 0
        : (await (db.select(db.fertilizers)
                  ..where((t) => t.id.isIn(manifest.fertilizerIds)))
                .get())
            .length;

    final hasAny =
        demoPlantCount > 0 ||
        demoPropagationCount > 0 ||
        demoSpaceCount > 0 ||
        demoSoilMixCount > 0 ||
        demoFertilizerCount > 0;

    if (!hasAny) {
      await clearSavedManifest();
      return DemoDataStatus.none;
    }

    return DemoDataStatus(
      hasDemoData: true,
      demoPlantCount: demoPlantCount,
      demoPropagationCount: demoPropagationCount,
      demoSpaceCount: demoSpaceCount,
      demoSoilMixCount: demoSoilMixCount,
      demoFertilizerCount: demoFertilizerCount,
      userPlantCount: userPlantCount,
    );
  }

  /// Selectively removes ONLY the records originally seeded by [seedSampleData],
  /// while keeping every user-created plant, cutting, schedule, log, photo,
  /// diagnosis, wishlist item, and any shared space/mix/fertilizer referenced by
  /// user data completely intact.
  static Future<DemoClearResult> clearDemoData(AppDatabase db) async {
    final manifest = await loadManifest();
    if (manifest == null || manifest.isEmpty) {
      return const DemoClearResult();
    }

    var removedPropagations = 0;
    var removedPlants = 0;
    var removedSoilMixes = 0;
    var removedFertilizers = 0;
    var removedSpaces = 0;
    var preservedUserPlants = 0;
    var preservedSharedSpaces = 0;

    await db.transaction(() async {
      // 1. Delete only demo propagations (user cuttings stay intact).
      if (manifest.propagationIds.isNotEmpty) {
        removedPropagations =
            await (db.delete(db.propagations)
                  ..where((t) => t.id.isIn(manifest.propagationIds)))
                .go();
      }

      // 2. Delete only demo plants (their demo schedules/logs/photos/diagnoses
      //    cascade-delete; user cuttings referencing a demo parent get
      //    parentPlantId = NULL via FK onDelete: setNull).
      if (manifest.plantIds.isNotEmpty) {
        removedPlants = await (db.delete(db.plants)
              ..where((t) => t.id.isIn(manifest.plantIds)))
            .go();
      }

      // 3. Inspect remaining (user-owned) plants, schedules, and logs so we
      //    never violate foreign keys or strip a recipe/space the user adopted.
      final remainingPlants = await db.select(db.plants).get();
      preservedUserPlants = remainingPlants.length;
      final inUseSpaceIds = remainingPlants.map((p) => p.spaceId).toSet();
      final inUseSoilMixIds = remainingPlants
          .map((p) => p.soilMixId)
          .whereType<int>()
          .toSet();

      final remainingSchedules = await db.select(db.careSchedules).get();
      final remainingLogs = await db.select(db.careLogs).get();
      final inUseFertilizerIds = <int>{
        ...remainingSchedules.map((s) => s.fertilizerId).whereType<int>(),
        ...remainingLogs.map((l) => l.fertilizerId).whereType<int>(),
      };

      // 4. Delete demo soil mixes not used by any user plant.
      final removableSoilMixIds = manifest.soilMixIds
          .where((id) => !inUseSoilMixIds.contains(id))
          .toList(growable: false);
      if (removableSoilMixIds.isNotEmpty) {
        removedSoilMixes = await (db.delete(db.soilMixes)
              ..where((t) => t.id.isIn(removableSoilMixIds)))
            .go();
      }

      // 5. Delete demo fertilizers not used by any user schedule or log.
      final removableFertilizerIds = manifest.fertilizerIds
          .where((id) => !inUseFertilizerIds.contains(id))
          .toList(growable: false);
      if (removableFertilizerIds.isNotEmpty) {
        removedFertilizers = await (db.delete(db.fertilizers)
              ..where((t) => t.id.isIn(removableFertilizerIds)))
            .go();
      }

      // 6. Delete demo spaces that have no remaining user plants.
      final removableSpaceIds = <int>[];
      for (final spaceId in manifest.spaceIds) {
        if (inUseSpaceIds.contains(spaceId)) {
          preservedSharedSpaces++;
        } else {
          removableSpaceIds.add(spaceId);
        }
      }
      if (removableSpaceIds.isNotEmpty) {
        removedSpaces = await (db.delete(db.spaces)
              ..where((t) => t.id.isIn(removableSpaceIds)))
            .go();
      }
    });

    await clearSavedManifest();

    return DemoClearResult(
      removedPlants: removedPlants,
      removedPropagations: removedPropagations,
      removedSpaces: removedSpaces,
      removedSoilMixes: removedSoilMixes,
      removedFertilizers: removedFertilizers,
      preservedUserPlants: preservedUserPlants,
      preservedSharedSpaces: preservedSharedSpaces,
    );
  }
}
