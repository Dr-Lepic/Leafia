// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'plants_dao.dart';

// ignore_for_file: type=lint
mixin _$PlantsDaoMixin on DatabaseAccessor<AppDatabase> {
  $SpacesTable get spaces => attachedDatabase.spaces;
  $SoilMixesTable get soilMixes => attachedDatabase.soilMixes;
  $PlantsTable get plants => attachedDatabase.plants;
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
  $$GrowthPhotosTableTableManager get growthPhotos =>
      $$GrowthPhotosTableTableManager(_db.attachedDatabase, _db.growthPhotos);
}
