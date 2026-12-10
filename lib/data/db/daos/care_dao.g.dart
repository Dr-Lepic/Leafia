// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'care_dao.dart';

// ignore_for_file: type=lint
mixin _$CareDaoMixin on DatabaseAccessor<AppDatabase> {
  $SpacesTable get spaces => attachedDatabase.spaces;
  $SoilMixesTable get soilMixes => attachedDatabase.soilMixes;
  $PlantsTable get plants => attachedDatabase.plants;
  $FertilizersTable get fertilizers => attachedDatabase.fertilizers;
  $CareSchedulesTable get careSchedules => attachedDatabase.careSchedules;
  $CareLogsTable get careLogs => attachedDatabase.careLogs;
  CareDaoManager get managers => CareDaoManager(this);
}

class CareDaoManager {
  final _$CareDaoMixin _db;
  CareDaoManager(this._db);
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
  $$CareLogsTableTableManager get careLogs =>
      $$CareLogsTableTableManager(_db.attachedDatabase, _db.careLogs);
}
