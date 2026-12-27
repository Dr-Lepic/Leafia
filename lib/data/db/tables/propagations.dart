import 'package:drift/drift.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:leafia/data/db/tables/plants.dart';

class Propagations extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get parentPlantId => integer().nullable().references(
    Plants,
    #id,
    onDelete: KeyAction.setNull,
  )();
  TextColumn get name => text().withLength(min: 1, max: 100)();
  TextColumn get speciesName => text().nullable()();
  TextColumn get medium => textEnum<PropagationMedium>()();
  TextColumn get containerNote => text().nullable()();
  TextColumn get stage => textEnum<PropagationStage>().clientDefault(
    () => PropagationStage.cutting.name,
  )();
  DateTimeColumn get startedAt => dateTime().withDefault(currentDateAndTime)();
  IntColumn get waterRefreshIntervalDays => integer().nullable()();
  DateTimeColumn get nextWaterRefreshAt => dateTime().nullable()();
  TextColumn get photoPath => text().nullable()();
  TextColumn get notes => text().nullable()();
}
