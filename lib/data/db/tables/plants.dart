import 'package:drift/drift.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:leafia/data/db/tables/soil_mixes.dart';
import 'package:leafia/data/db/tables/spaces.dart';

class Plants extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get spaceId => integer().references(Spaces, #id)();
  IntColumn get soilMixId => integer().nullable().references(
    SoilMixes,
    #id,
    onDelete: KeyAction.setNull,
  )();
  TextColumn get nickname => text().withLength(min: 1, max: 100)();
  TextColumn get speciesName => text().withLength(min: 1, max: 120)();
  TextColumn get coverPhotoPath => text().nullable()();
  DateTimeColumn get acquiredAt => dateTime().nullable()();
  TextColumn get potMaterial => textEnum<PotMaterial>()();
  RealColumn get potSizeInches => real().nullable()();
  BoolColumn get hasDrainage => boolean().withDefault(const Constant(true))();
  TextColumn get wateringMethod => textEnum<WateringMethod>()();
  BoolColumn get mistingSensitive =>
      boolean().withDefault(const Constant(false))();
  BoolColumn get petSafe => boolean().nullable()();
  TextColumn get status => textEnum<PlantStatus>().clientDefault(
    () => PlantStatus.thriving.name,
  )();
  TextColumn get notes => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}
