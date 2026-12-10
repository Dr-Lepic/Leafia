import 'package:drift/drift.dart';

@DataClassName('SoilMix')
class SoilMixes extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 100)();
  TextColumn get notes => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

class SoilMixIngredients extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get mixId =>
      integer().references(SoilMixes, #id, onDelete: KeyAction.cascade)();
  TextColumn get ingredientName => text().withLength(min: 1, max: 80)();
  IntColumn get percentage => integer()();
  TextColumn get colorHex => text().withLength(min: 4, max: 9)();
}
