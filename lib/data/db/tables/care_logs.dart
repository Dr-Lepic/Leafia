import 'package:drift/drift.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:leafia/data/db/tables/care_schedules.dart';
import 'package:leafia/data/db/tables/fertilizers.dart';
import 'package:leafia/data/db/tables/plants.dart';

class CareLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get plantId =>
      integer().references(Plants, #id, onDelete: KeyAction.cascade)();
  IntColumn get scheduleId => integer().nullable().references(
    CareSchedules,
    #id,
    onDelete: KeyAction.setNull,
  )();
  TextColumn get taskType => textEnum<CareTaskType>()();
  TextColumn get action => textEnum<CareLogAction>()();
  DateTimeColumn get loggedAt => dateTime().withDefault(currentDateAndTime)();
  IntColumn get fertilizerId => integer().nullable().references(
    Fertilizers,
    #id,
    onDelete: KeyAction.setNull,
  )();
  TextColumn get dilutionUsed => text().nullable()();
  TextColumn get notes => text().nullable()();
}
