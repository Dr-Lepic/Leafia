// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'plants_dao.dart';

// ignore_for_file: type=lint
mixin _$PlantsDaoMixin on DatabaseAccessor<AppDatabase> {
  $SpacesTable get spaces => attachedDatabase.spaces;
  $SoilMixesTable get soilMixes => attachedDatabase.soilMixes;
  $PlantsTable get plants => attachedDatabase.plants;
  $FertilizersTable get fertilizers => attachedDatabase.fertilizers;
  $CareSchedulesTable get careSchedules => attachedDatabase.careSchedules;
  $GrowthPhotosTable get growthPhotos => attachedDatabase.growthPhotos;
  PlantsDaoManager get managers => PlantsDaoManager(this);
}

class PlantsDaoManager {
  final _$PlantsDaoMixin _db;
  PlantsDaoManager(this._db);
  $$SpacesTableTableManager get spaces =>
      $$SpacesTableTableManager(_db.attachedDatabase, _db.spaces);
  $$SoilMixesTableTableManager get soilMixes =>
      $$SoilMixesTableTableManager(_db.attachedDatabase, _db.soilMixes);
  $$PlantsTableTableManager get plants =>
      $$PlantsTableTableManager(_db.attachedDatabase, _db.plants);
  $$FertilizersTableTableManager get fertilizers =>
      $$FertilizersTableTableManager(_db.attachedDatabase, _db.fertilizers);
  $$CareSchedulesTableTableManager get careSchedules =>
      $$CareSchedulesTableTableManager(_db.attachedDatabase, _db.careSchedules);
  $$GrowthPhotosTableTableManager get growthPhotos =>
      $$GrowthPhotosTableTableManager(_db.attachedDatabase, _db.growthPhotos);
}
