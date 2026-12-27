// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'propagations_dao.dart';

// ignore_for_file: type=lint
mixin _$PropagationsDaoMixin on DatabaseAccessor<AppDatabase> {
  $SpacesTable get spaces => attachedDatabase.spaces;
  $SoilMixesTable get soilMixes => attachedDatabase.soilMixes;
  $PlantsTable get plants => attachedDatabase.plants;
  $PropagationsTable get propagations => attachedDatabase.propagations;
  PropagationsDaoManager get managers => PropagationsDaoManager(this);
}

class PropagationsDaoManager {
  final _$PropagationsDaoMixin _db;
  PropagationsDaoManager(this._db);
  $$SpacesTableTableManager get spaces =>
      $$SpacesTableTableManager(_db.attachedDatabase, _db.spaces);
  $$SoilMixesTableTableManager get soilMixes =>
      $$SoilMixesTableTableManager(_db.attachedDatabase, _db.soilMixes);
  $$PlantsTableTableManager get plants =>
      $$PlantsTableTableManager(_db.attachedDatabase, _db.plants);
  $$PropagationsTableTableManager get propagations =>
      $$PropagationsTableTableManager(_db.attachedDatabase, _db.propagations);
}
