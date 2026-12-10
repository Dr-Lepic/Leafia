import 'package:drift/drift.dart';
import 'package:leafia/data/db/tables/plants.dart';

class GrowthPhotos extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get plantId =>
      integer().references(Plants, #id, onDelete: KeyAction.cascade)();
  TextColumn get filePath => text()();
  DateTimeColumn get takenAt => dateTime().withDefault(currentDateAndTime)();
  TextColumn get note => text().nullable()();
}
