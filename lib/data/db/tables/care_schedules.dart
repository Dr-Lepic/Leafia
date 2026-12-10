import 'package:drift/drift.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:leafia/data/db/tables/fertilizers.dart';
import 'package:leafia/data/db/tables/plants.dart';

class CareSchedules extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get plantId =>
      integer().references(Plants, #id, onDelete: KeyAction.cascade)();
  TextColumn get taskType => textEnum<CareTaskType>()();
  IntColumn get intervalDays => integer()();
  BoolColumn get adaptiveEnabled =>
      boolean().withDefault(const Constant(true))();
  DateTimeColumn get nextDueAt => dateTime()();
  DateTimeColumn get lastCompletedAt => dateTime().nullable()();
  IntColumn get snoozeCountCurrentCycle =>
      integer().withDefault(const Constant(0))();
  IntColumn get consecutiveSnoozeCycles =>
      integer().withDefault(const Constant(0))();
  IntColumn get fertilizerId => integer().nullable().references(
    Fertilizers,
    #id,
    onDelete: KeyAction.setNull,
  )();
  TextColumn get customNote => text().nullable()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
}
