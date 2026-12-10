// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'recipes_dao.dart';

// ignore_for_file: type=lint
mixin _$RecipesDaoMixin on DatabaseAccessor<AppDatabase> {
  $SoilMixesTable get soilMixes => attachedDatabase.soilMixes;
  $SoilMixIngredientsTable get soilMixIngredients =>
      attachedDatabase.soilMixIngredients;
  $FertilizersTable get fertilizers => attachedDatabase.fertilizers;
  $SpacesTable get spaces => attachedDatabase.spaces;
  $PlantsTable get plants => attachedDatabase.plants;
  $CareSchedulesTable get careSchedules => attachedDatabase.careSchedules;
  $CareLogsTable get careLogs => attachedDatabase.careLogs;
  RecipesDaoManager get managers => RecipesDaoManager(this);
}

class RecipesDaoManager {
  final _$RecipesDaoMixin _db;
  RecipesDaoManager(this._db);
  $$SoilMixesTableTableManager get soilMixes =>
      $$SoilMixesTableTableManager(_db.attachedDatabase, _db.soilMixes);
  $$SoilMixIngredientsTableTableManager get soilMixIngredients =>
      $$SoilMixIngredientsTableTableManager(
        _db.attachedDatabase,
        _db.soilMixIngredients,
      );
  $$FertilizersTableTableManager get fertilizers =>
      $$FertilizersTableTableManager(_db.attachedDatabase, _db.fertilizers);
  $$SpacesTableTableManager get spaces =>
      $$SpacesTableTableManager(_db.attachedDatabase, _db.spaces);
  $$PlantsTableTableManager get plants =>
      $$PlantsTableTableManager(_db.attachedDatabase, _db.plants);
  $$CareSchedulesTableTableManager get careSchedules =>
      $$CareSchedulesTableTableManager(_db.attachedDatabase, _db.careSchedules);
  $$CareLogsTableTableManager get careLogs =>
      $$CareLogsTableTableManager(_db.attachedDatabase, _db.careLogs);
}
