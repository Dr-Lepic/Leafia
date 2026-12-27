import 'package:drift/drift.dart';
import 'package:leafia/data/db/tables/spaces.dart';

/// Desired houseplants saved to the user's Wishlist (Drift schema v2).
class WishlistItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get speciesKey => text().nullable()();
  TextColumn get commonName => text().withLength(min: 1, max: 120)();
  TextColumn get speciesName => text().withLength(min: 1, max: 120)();
  IntColumn get targetSpaceId => integer().nullable().references(
    Spaces,
    #id,
    onDelete: KeyAction.setNull,
  )();
  TextColumn get notes => text().nullable()();
  TextColumn get photoPath => text().nullable()();
  IntColumn get priority => integer().withDefault(const Constant(2))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}
