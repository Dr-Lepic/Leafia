// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'health_diagnoses_dao.dart';

// ignore_for_file: type=lint
mixin _$HealthDiagnosesDaoMixin on DatabaseAccessor<AppDatabase> {
  $SpacesTable get spaces => attachedDatabase.spaces;
  $SoilMixesTable get soilMixes => attachedDatabase.soilMixes;
  $PlantsTable get plants => attachedDatabase.plants;
  $HealthDiagnosesTable get healthDiagnoses => attachedDatabase.healthDiagnoses;
  HealthDiagnosesDaoManager get managers => HealthDiagnosesDaoManager(this);
}

class HealthDiagnosesDaoManager {
  final _$HealthDiagnosesDaoMixin _db;
  HealthDiagnosesDaoManager(this._db);
  $$SpacesTableTableManager get spaces =>
      $$SpacesTableTableManager(_db.attachedDatabase, _db.spaces);
  $$SoilMixesTableTableManager get soilMixes =>
      $$SoilMixesTableTableManager(_db.attachedDatabase, _db.soilMixes);
  $$PlantsTableTableManager get plants =>
      $$PlantsTableTableManager(_db.attachedDatabase, _db.plants);
  $$HealthDiagnosesTableTableManager get healthDiagnoses =>
      $$HealthDiagnosesTableTableManager(
        _db.attachedDatabase,
        _db.healthDiagnoses,
      );
}
