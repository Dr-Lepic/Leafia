import 'package:drift/drift.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/db/tables/growth_photos.dart';
import 'package:leafia/data/db/tables/plants.dart';

part 'plants_dao.g.dart';

@DriftAccessor(tables: [Plants, GrowthPhotos])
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

  Future<int> createPlant(PlantsCompanion entry) {
    return into(plants).insert(entry);
  }

  Future<bool> updatePlant(PlantsCompanion entry) {
    return update(plants).replace(entry);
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
