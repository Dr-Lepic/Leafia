import 'package:drift/drift.dart';
import 'package:leafia/data/db/enums.dart';

class Spaces extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 80)();
  TextColumn get lightLevel => textEnum<LightLevel>()();
  TextColumn get airflowNote => text().withDefault(const Constant(''))();
  IntColumn get measuredLux => integer().nullable()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}
