import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:leafia/data/db/daos/care_dao.dart';
import 'package:leafia/data/db/daos/health_diagnoses_dao.dart';
import 'package:leafia/data/db/daos/plants_dao.dart';
import 'package:leafia/data/db/daos/propagations_dao.dart';
import 'package:leafia/data/db/daos/recipes_dao.dart';
import 'package:leafia/data/db/daos/spaces_dao.dart';
import 'package:leafia/data/db/daos/wishlist_dao.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:leafia/data/db/tables/care_logs.dart';
import 'package:leafia/data/db/tables/care_schedules.dart';
import 'package:leafia/data/db/tables/fertilizers.dart';
import 'package:leafia/data/db/tables/growth_photos.dart';
import 'package:leafia/data/db/tables/health_diagnoses.dart';
import 'package:leafia/data/db/tables/plants.dart';
import 'package:leafia/data/db/tables/propagations.dart';
import 'package:leafia/data/db/tables/soil_mixes.dart';
import 'package:leafia/data/db/tables/spaces.dart';
import 'package:leafia/data/db/tables/wishlist_items.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Spaces,
    SoilMixes,
    SoilMixIngredients,
    Fertilizers,
    Plants,
    CareSchedules,
    CareLogs,
    GrowthPhotos,
    Propagations,
    WishlistItems,
    HealthDiagnoses,
  ],
  daos: [
    SpacesDao,
    PlantsDao,
    CareDao,
    RecipesDao,
    PropagationsDao,
    WishlistDao,
    HealthDiagnosesDao,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (Migrator m) async {
      await m.createAll();
    },
    onUpgrade: (Migrator m, int from, int to) async {
      if (from < 2) {
        await m.addColumn(spaces, spaces.measuredLux);
        await m.createTable(wishlistItems);
        await m.createTable(healthDiagnoses);
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  static QueryExecutor _openConnection() {
    return driftDatabase(name: 'leafia_db');
  }
}
