import 'package:drift/drift.dart';
import 'package:leafia/core/services/adaptive_watering_scheduler.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:leafia/data/db/tables/care_schedules.dart';
import 'package:leafia/data/db/tables/fertilizers.dart';
import 'package:leafia/data/db/tables/growth_photos.dart';
import 'package:leafia/data/db/tables/plants.dart';
import 'package:leafia/data/db/tables/soil_mixes.dart';
import 'package:leafia/data/db/tables/spaces.dart';

part 'plants_dao.g.dart';

/// Joined summary for each card in the My Plants 2-column grid.
class PlantSummary {
  const PlantSummary({
    required this.plant,
    required this.space,
    this.soilMix,
    this.nextWaterSchedule,
  });

  final Plant plant;
  final Space space;
  final SoilMix? soilMix;
  final CareSchedule? nextWaterSchedule;
}

/// Complete joined payload for the Plant Passport detail screen.
class PlantPassportData {
  const PlantPassportData({
    required this.plant,
    required this.space,
    this.soilMix,
    required this.schedules,
    required this.fertilizersById,
    required this.growthPhotos,
  });

  final Plant plant;
  final Space space;
  final SoilMix? soilMix;
  final List<CareSchedule> schedules;
  final Map<int, Fertilizer> fertilizersById;
  final List<GrowthPhoto> growthPhotos;

  CareSchedule? get primaryWaterSchedule {
    for (final s in schedules) {
      if (s.taskType == CareTaskType.water && s.isActive) return s;
    }
    return null;
  }

  /// Next active schedule ordered earliest first (defaults to water if tied).
  CareSchedule? get nextDueSchedule {
    final active = schedules.where((s) => s.isActive).toList();
    if (active.isEmpty) return null;
    active.sort((a, b) {
      final dateCmp = a.nextDueAt.compareTo(b.nextDueAt);
      if (dateCmp != 0) return dateCmp;
      if (a.taskType == CareTaskType.water) return -1;
      if (b.taskType == CareTaskType.water) return 1;
      return a.id.compareTo(b.id);
    });
    return active.first;
  }
}

@DriftAccessor(
  tables: [
    Plants,
    Spaces,
    SoilMixes,
    CareSchedules,
    Fertilizers,
    GrowthPhotos,
  ],
)
class PlantsDao extends DatabaseAccessor<AppDatabase> with _$PlantsDaoMixin {
  PlantsDao(super.db);

  Stream<List<Plant>> watchAllPlants() {
    return (select(plants)..orderBy([(t) => OrderingTerm.asc(t.nickname)]))
        .watch();
  }

  Stream<List<Plant>> watchPlantsBySpace(int spaceId) {
    return (select(plants)
          ..where((t) => t.spaceId.equals(spaceId))
          ..orderBy([(t) => OrderingTerm.asc(t.nickname)]))
        .watch();
  }

  Stream<Plant?> watchPlantById(int plantId) {
    return (select(plants)..where((t) => t.id.equals(plantId)))
        .watchSingleOrNull();
  }

  /// Reactive joined list of plants with space, soil mix, and active water schedule.
  Stream<List<PlantSummary>> watchPlantSummaries() {
    final query = select(plants).join([
      innerJoin(spaces, spaces.id.equalsExp(plants.spaceId)),
      leftOuterJoin(soilMixes, soilMixes.id.equalsExp(plants.soilMixId)),
      leftOuterJoin(
        careSchedules,
        careSchedules.plantId.equalsExp(plants.id) &
            careSchedules.taskType.equalsValue(CareTaskType.water) &
            careSchedules.isActive.equals(true),
      ),
    ])
      ..orderBy([
        OrderingTerm.asc(plants.nickname),
        OrderingTerm.asc(careSchedules.nextDueAt),
      ]);

    return query.watch().map((rows) {
      final byId = <int, PlantSummary>{};
      for (final row in rows) {
        final plant = row.readTable(plants);
        if (byId.containsKey(plant.id)) continue;
        byId[plant.id] = PlantSummary(
          plant: plant,
          space: row.readTable(spaces),
          soilMix: row.readTableOrNull(soilMixes),
          nextWaterSchedule: row.readTableOrNull(careSchedules),
        );
      }
      return byId.values.toList();
    });
  }

  /// Reactive full passport view for a single plant.
  Stream<PlantPassportData?> watchPlantPassport(int plantId) {
    final query = select(plants).join([
      innerJoin(spaces, spaces.id.equalsExp(plants.spaceId)),
      leftOuterJoin(soilMixes, soilMixes.id.equalsExp(plants.soilMixId)),
      leftOuterJoin(careSchedules, careSchedules.plantId.equalsExp(plants.id)),
      leftOuterJoin(
        fertilizers,
        fertilizers.id.equalsExp(careSchedules.fertilizerId),
      ),
      leftOuterJoin(growthPhotos, growthPhotos.plantId.equalsExp(plants.id)),
    ])
      ..where(plants.id.equals(plantId));

    return query.watch().map((rows) {
      if (rows.isEmpty) return null;

      final first = rows.first;
      final plant = first.readTable(plants);
      final space = first.readTable(spaces);
      final mix = first.readTableOrNull(soilMixes);

      final schedulesById = <int, CareSchedule>{};
      final fertilizersById = <int, Fertilizer>{};
      final photosById = <int, GrowthPhoto>{};

      for (final row in rows) {
        final schedule = row.readTableOrNull(careSchedules);
        if (schedule != null) {
          schedulesById[schedule.id] = schedule;
        }
        final fert = row.readTableOrNull(fertilizers);
        if (fert != null) {
          fertilizersById[fert.id] = fert;
        }
        final photo = row.readTableOrNull(growthPhotos);
        if (photo != null) {
          photosById[photo.id] = photo;
        }
      }

      final sortedSchedules = schedulesById.values.toList()
        ..sort((a, b) {
          if (a.taskType == CareTaskType.water &&
              b.taskType != CareTaskType.water) {
            return -1;
          }
          if (b.taskType == CareTaskType.water &&
              a.taskType != CareTaskType.water) {
            return 1;
          }
          return a.nextDueAt.compareTo(b.nextDueAt);
        });

      final sortedPhotos = photosById.values.toList()
        ..sort((a, b) => a.takenAt.compareTo(b.takenAt));

      return PlantPassportData(
        plant: plant,
        space: space,
        soilMix: mix,
        schedules: List.unmodifiable(sortedSchedules),
        fertilizersById: Map.unmodifiable(fertilizersById),
        growthPhotos: List.unmodifiable(sortedPhotos),
      );
    });
  }

  Future<int> createPlant(PlantsCompanion entry) {
    return into(plants).insert(entry);
  }

  /// Transactionally creates a plant and an optional default watering schedule.
  Future<int> createPlantWithDefaultSchedule({
    required PlantsCompanion plant,
    int? wateringIntervalDays,
    DateTime? now,
  }) async {
    final today = AdaptiveWateringScheduler.dateOnly(now ?? DateTime.now());
    return transaction(() async {
      final plantId = await into(plants).insert(plant);
      if (wateringIntervalDays != null && wateringIntervalDays >= 1) {
        await into(careSchedules).insert(
          CareSchedulesCompanion.insert(
            plantId: plantId,
            taskType: CareTaskType.water,
            intervalDays: wateringIntervalDays,
            adaptiveEnabled: const Value(true),
            nextDueAt: today.add(Duration(days: wateringIntervalDays)),
          ),
        );
      }
      return plantId;
    });
  }

  Future<bool> updatePlant(PlantsCompanion entry) {
    return update(plants).replace(entry);
  }

  Future<int> updatePlantFields(int plantId, PlantsCompanion entry) {
    return (update(plants)..where((t) => t.id.equals(plantId))).write(entry);
  }

  Future<void> updatePlantStatus(int plantId, PlantStatus status) async {
    await (update(plants)..where((t) => t.id.equals(plantId))).write(
      PlantsCompanion(status: Value(status)),
    );
  }

  Future<int> deletePlant(int plantId) {
    return (delete(plants)..where((t) => t.id.equals(plantId))).go();
  }

  Stream<List<GrowthPhoto>> watchGrowthPhotosForPlant(int plantId) {
    return (select(growthPhotos)
          ..where((t) => t.plantId.equals(plantId))
          ..orderBy([(t) => OrderingTerm.asc(t.takenAt)]))
        .watch();
  }

  Future<int> addGrowthPhoto(GrowthPhotosCompanion entry) {
    return into(growthPhotos).insert(entry);
  }

  Future<int> deleteGrowthPhoto(int photoId) {
    return (delete(growthPhotos)..where((t) => t.id.equals(photoId))).go();
  }
}
