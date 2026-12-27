import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leafia/core/services/backup_service.dart';
import 'package:leafia/core/services/photo_storage_service.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart' as sqlite;

/// Creates an authentic Drift schema v1 SQLite database file populated with
/// representative rows across all 9 v1 tables and `PRAGMA user_version = 1`.
void createSeededV1DatabaseFile(File dbFile) {
  final rawDb = sqlite.sqlite3.open(dbFile.path);
  try {
    rawDb.execute('PRAGMA foreign_keys = ON;');
    rawDb.execute('''
      CREATE TABLE spaces (
        id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        light_level TEXT NOT NULL,
        airflow_note TEXT NOT NULL DEFAULT '',
        sort_order INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER))
      );
    ''');
    rawDb.execute('''
      CREATE TABLE soil_mixes (
        id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        notes TEXT NOT NULL DEFAULT '',
        created_at INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER))
      );
    ''');
    rawDb.execute('''
      CREATE TABLE soil_mix_ingredients (
        id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        mix_id INTEGER NOT NULL REFERENCES soil_mixes (id) ON DELETE CASCADE,
        ingredient_name TEXT NOT NULL,
        percentage INTEGER NOT NULL,
        color_hex TEXT NOT NULL
      );
    ''');
    rawDb.execute('''
      CREATE TABLE fertilizers (
        id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        npk_ratio TEXT NULL,
        default_dilution TEXT NULL,
        notes TEXT NULL,
        created_at INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER))
      );
    ''');
    rawDb.execute('''
      CREATE TABLE plants (
        id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        space_id INTEGER NOT NULL REFERENCES spaces (id),
        soil_mix_id INTEGER NULL REFERENCES soil_mixes (id) ON DELETE SET NULL,
        nickname TEXT NOT NULL,
        species_name TEXT NOT NULL,
        cover_photo_path TEXT NULL,
        acquired_at INTEGER NULL,
        pot_material TEXT NOT NULL,
        pot_size_inches REAL NULL,
        has_drainage INTEGER NOT NULL DEFAULT 1 CHECK (has_drainage IN (0, 1)),
        watering_method TEXT NOT NULL,
        misting_sensitive INTEGER NOT NULL DEFAULT 0 CHECK (misting_sensitive IN (0, 1)),
        pet_safe INTEGER NULL CHECK (pet_safe IN (0, 1)),
        status TEXT NOT NULL,
        notes TEXT NULL,
        created_at INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER))
      );
    ''');
    rawDb.execute('''
      CREATE TABLE care_schedules (
        id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        plant_id INTEGER NOT NULL REFERENCES plants (id) ON DELETE CASCADE,
        task_type TEXT NOT NULL,
        interval_days INTEGER NOT NULL,
        adaptive_enabled INTEGER NOT NULL DEFAULT 1 CHECK (adaptive_enabled IN (0, 1)),
        next_due_at INTEGER NOT NULL,
        last_completed_at INTEGER NULL,
        snooze_count_current_cycle INTEGER NOT NULL DEFAULT 0,
        consecutive_snooze_cycles INTEGER NOT NULL DEFAULT 0,
        fertilizer_id INTEGER NULL REFERENCES fertilizers (id) ON DELETE SET NULL,
        custom_note TEXT NULL,
        is_active INTEGER NOT NULL DEFAULT 1 CHECK (is_active IN (0, 1))
      );
    ''');
    rawDb.execute('''
      CREATE TABLE care_logs (
        id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        plant_id INTEGER NOT NULL REFERENCES plants (id) ON DELETE CASCADE,
        schedule_id INTEGER NULL REFERENCES care_schedules (id) ON DELETE SET NULL,
        task_type TEXT NOT NULL,
        action TEXT NOT NULL,
        logged_at INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER)),
        fertilizer_id INTEGER NULL REFERENCES fertilizers (id) ON DELETE SET NULL,
        dilution_used TEXT NULL,
        notes TEXT NULL
      );
    ''');
    rawDb.execute('''
      CREATE TABLE growth_photos (
        id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        plant_id INTEGER NOT NULL REFERENCES plants (id) ON DELETE CASCADE,
        file_path TEXT NOT NULL,
        taken_at INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER)),
        note TEXT NULL
      );
    ''');
    rawDb.execute('''
      CREATE TABLE propagations (
        id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        parent_plant_id INTEGER NULL REFERENCES plants (id) ON DELETE SET NULL,
        name TEXT NOT NULL,
        species_name TEXT NULL,
        medium TEXT NOT NULL,
        container_note TEXT NULL,
        stage TEXT NOT NULL,
        started_at INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER)),
        water_refresh_interval_days INTEGER NULL,
        next_water_refresh_at INTEGER NULL,
        photo_path TEXT NULL,
        notes TEXT NULL
      );
    ''');

    final ts = DateTime(2026, 12, 10, 9, 0).millisecondsSinceEpoch ~/ 1000;
    final dueTs = DateTime(2026, 12, 15).millisecondsSinceEpoch ~/ 1000;

    rawDb.execute(
      "INSERT INTO spaces (id, name, light_level, airflow_note, sort_order, created_at) "
      "VALUES (1, 'Shaded Veranda', 'brightIndirect', 'High Airflow', 0, $ts);",
    );
    rawDb.execute(
      "INSERT INTO soil_mixes (id, name, notes, created_at) "
      "VALUES (1, 'Chunky Aroid Mix', 'Airy blend', $ts);",
    );
    rawDb.execute(
      "INSERT INTO soil_mix_ingredients (mix_id, ingredient_name, percentage, color_hex) "
      "VALUES (1, 'Coco Peat', 60, '#C86D51'), (1, 'Perlite', 40, '#2D5A43');",
    );
    rawDb.execute(
      "INSERT INTO fertilizers (id, name, npk_ratio, default_dilution, notes, created_at) "
      "VALUES (1, 'Liquid Kelp', '4-1-5', '5ml/L', 'Gentle boost', $ts);",
    );
    rawDb.execute(
      "INSERT INTO plants (id, space_id, soil_mix_id, nickname, species_name, cover_photo_path, "
      "pot_material, pot_size_inches, has_drainage, watering_method, misting_sensitive, pet_safe, status, notes, created_at) "
      "VALUES (1, 1, 1, 'Monstera Adansonii', 'Monstera adansonii', 'leafia_photos/cover_v1.jpg', "
      "'terracotta', 6.0, 1, 'topWater', 0, 0, 'thriving', 'V1 preserved note', $ts);",
    );
    rawDb.execute(
      "INSERT INTO care_schedules (id, plant_id, task_type, interval_days, adaptive_enabled, "
      "next_due_at, fertilizer_id, is_active) "
      "VALUES (1, 1, 'water', 5, 1, $dueTs, NULL, 1);",
    );
    rawDb.execute(
      "INSERT INTO care_logs (id, plant_id, schedule_id, task_type, action, logged_at, notes) "
      "VALUES (1, 1, 1, 'water', 'completed', $ts, 'First v1 watering');",
    );
    rawDb.execute(
      "INSERT INTO growth_photos (id, plant_id, file_path, taken_at, note) "
      "VALUES (1, 1, 'leafia_photos/growth_v1.jpg', $ts, 'First leaf');",
    );
    rawDb.execute(
      "INSERT INTO propagations (id, parent_plant_id, name, species_name, medium, stage, started_at) "
      "VALUES (1, 1, 'Adansonii Top Cut', 'Monstera adansonii', 'water', 'rooting', $ts);",
    );

    rawDb.execute('PRAGMA user_version = 1;');
  } finally {
    rawDb.close();
  }
}

void main() {
  group('Drift Schema v1 -> v2 Migration Safety', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('leafia_m6_migration_');
    });

    tearDown(() async {
      if (tempDir.existsSync()) {
        await tempDir.delete(recursive: true);
      }
    });

    test(
      'upgrades v1 SQLite database to v2 with zero data loss and enables new v2 tables/columns',
      () async {
        final v1File = File(p.join(tempDir.path, 'leafia_v1.sqlite'));
        createSeededV1DatabaseFile(v1File);

        final db = AppDatabase(NativeDatabase(v1File));
        try {
          // Opening and querying triggers Drift onUpgrade(1 -> 2) and beforeOpen.
          final spaces = await db.spacesDao.watchAllSpaces().first;
          expect(spaces, hasLength(1));
          expect(spaces.single.name, 'Shaded Veranda');
          expect(spaces.single.lightLevel, LightLevel.brightIndirect);
          expect(spaces.single.airflowNote, 'High Airflow');
          expect(spaces.single.measuredLux, isNull);

          // Verify SQLite user_version bumped to 2 and foreign_keys enabled.
          final userVersion = await db
              .customSelect('PRAGMA user_version')
              .getSingle();
          expect(userVersion.read<int>('user_version'), 2);
          final fkEnabled = await db
              .customSelect('PRAGMA foreign_keys')
              .getSingle();
          expect(fkEnabled.read<int>('foreign_keys'), 1);

          // Verify all 9 v1 tables preserved data cleanly.
          final mixes = await db.recipesDao.watchSoilMixesWithIngredients().first;
          expect(mixes, hasLength(1));
          expect(mixes.single.mix.name, 'Chunky Aroid Mix');
          expect(mixes.single.ingredients, hasLength(2));

          final fertilizers = await db.recipesDao.watchAllFertilizers().first;
          expect(fertilizers, hasLength(1));
          expect(fertilizers.single.name, 'Liquid Kelp');

          final plants = await db.plantsDao.watchAllPlants().first;
          expect(plants, hasLength(1));
          expect(plants.single.nickname, 'Monstera Adansonii');
          expect(plants.single.notes, 'V1 preserved note');

          final schedules = await db.careDao.watchSchedulesForPlant(1).first;
          expect(schedules, hasLength(1));
          expect(schedules.single.intervalDays, 5);

          final logs = await db.select(db.careLogs).get();
          expect(logs, hasLength(1));
          expect(logs.single.notes, 'First v1 watering');

          final photos = await db.plantsDao.watchGrowthPhotosForPlant(1).first;
          expect(photos, hasLength(1));
          expect(photos.single.note, 'First leaf');

          final props = await db.propagationsDao.watchAllPropagations().first;
          expect(props, hasLength(1));
          expect(props.single.name, 'Adansonii Top Cut');

          // Verify new v2 column spaces.measuredLux can be written and read.
          await (db.update(db.spaces)..where((t) => t.id.equals(1))).write(
            const SpacesCompanion(measuredLux: Value(4800)),
          );
          final updatedSpace = await db.spacesDao.getSpaceById(1);
          expect(updatedSpace?.measuredLux, 4800);

          // Verify new v2 wishlist_items table works with FK to spaces.
          final wishId = await db.wishlistDao.createWishlistItem(
            WishlistItemsCompanion.insert(
              speciesKey: const Value('monstera_thai_constellation'),
              commonName: 'Monstera Thai Constellation',
              speciesName: 'Monstera deliciosa Thai Constellation',
              targetSpaceId: const Value(1),
              priority: const Value(3),
              notes: const Value('Watch local nursery restock'),
            ),
          );
          final wishlistRows = await db.wishlistDao
              .watchWishlistItemsWithSpace()
              .first;
          expect(wishlistRows, hasLength(1));
          expect(wishlistRows.single.item.id, wishId);
          expect(wishlistRows.single.targetSpace?.name, 'Shaded Veranda');

          // Verify new v2 health_diagnoses table works and cascades on plant delete.
          final diagId = await db.healthDiagnosesDao.createDiagnosis(
            HealthDiagnosesCompanion.insert(
              plantId: 1,
              diagnosisTitle: 'Spider Mites',
              causeCategory: const Value('pest'),
              severity: const Value('moderate'),
              symptomSummary: const Value('Fine webbing under leaves'),
              treatmentPlan: const Value('Neem oil spray weekly'),
            ),
          );
          final diagnoses = await db.healthDiagnosesDao
              .watchDiagnosesForPlant(1)
              .first;
          expect(diagnoses, hasLength(1));
          expect(diagnoses.single.id, diagId);
          expect(diagnoses.single.status, HealthDiagnosisStatus.active);
        } finally {
          await db.close();
        }
      },
    );

    test(
      'restoring a v1 ZIP backup upgrades seamlessly to schema v2 with zero data or photo loss',
      () async {
        // 1. Build a v1 ZIP backup archive containing a real v1 SQLite DB + photo.
        final v1DbFile = File(p.join(tempDir.path, 'source_v1.sqlite'));
        createSeededV1DatabaseFile(v1DbFile);
        final v1DbBytes = await v1DbFile.readAsBytes();
        final v1PhotoBytes = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 7, 8, 9]);

        final manifestBytes = utf8.encode(
          jsonEncode({
            'formatVersion': BackupService.formatVersion,
            'appVersion': '0.1.0-beta.1',
            'schemaVersion': 1,
            'exportedAt': '2026-12-10T09:00:00.000',
            'plantCount': 1,
            'photoCount': 1,
          }),
        );

        final archive = Archive()
          ..addFile(ArchiveFile.bytes(BackupService.manifestEntryName, manifestBytes))
          ..addFile(ArchiveFile.bytes(BackupService.databaseEntryName, v1DbBytes))
          ..addFile(
            ArchiveFile.bytes(
              '${PhotoStorageService.photosSubdir}/cover_v1.jpg',
              v1PhotoBytes,
            ),
          );

        final v1ZipFile = File(p.join(tempDir.path, 'leafia_v1_backup.zip'));
        await v1ZipFile.writeAsBytes(ZipEncoder().encode(archive), flush: true);

        // 2. Restore v1 ZIP into a clean documents directory using BackupService.
        final docsDir = Directory(p.join(tempDir.path, 'docs'));
        await docsDir.create(recursive: true);
        final liveDbFile = File(
          p.join(docsDir.path, BackupService.databaseEntryName),
        );

        final backupService = BackupService(
          documentsDirectoryProvider: () async => docsDir,
        );

        final inspection = await backupService.inspectBackup(v1ZipFile);
        expect(inspection.schemaVersion, 1);
        expect(inspection.plantCount, 1);
        expect(inspection.photoCount, 1);

        await backupService.restoreBackup(
          zipFile: v1ZipFile,
          closeCurrentDatabase: () async {},
        );

        // 3. Reopen live DB as v2 AppDatabase and verify seamless migration + photo.
        final migratedDb = AppDatabase(NativeDatabase(liveDbFile));
        try {
          final plants = await migratedDb.plantsDao.watchAllPlants().first;
          expect(plants, hasLength(1));
          expect(plants.single.nickname, 'Monstera Adansonii');
          expect(plants.single.coverPhotoPath, 'leafia_photos/cover_v1.jpg');

          final restoredPhoto = File(
            p.join(docsDir.path, 'leafia_photos', 'cover_v1.jpg'),
          );
          expect(restoredPhoto.existsSync(), isTrue);
          expect(await restoredPhoto.readAsBytes(), equals(v1PhotoBytes));

          final versionRow = await migratedDb
              .customSelect('PRAGMA user_version')
              .getSingle();
          expect(versionRow.read<int>('user_version'), 2);

          // New v2 wishlist table works right after restoring a v1 backup.
          await migratedDb.wishlistDao.createWishlistItem(
            WishlistItemsCompanion.insert(
              commonName: 'String of Turtles',
              speciesName: 'Peperomia prostrata',
            ),
          );
          final wishes = await migratedDb.wishlistDao
              .watchAllWishlistItems()
              .first;
          expect(wishes, hasLength(1));
        } finally {
          await migratedDb.close();
        }
      },
    );
  });

  group('WishlistDao & HealthDiagnosesDao v2 tests', () {
    late AppDatabase db;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
    });

    tearDown(() async {
      await db.close();
    });

    test(
      'WishlistDao orders by priority descending, tracks speciesKeys, and sets targetSpaceId null on space delete',
      () async {
        final spaceId = await db.spacesDao.createSpace(
          SpacesCompanion.insert(
            name: 'Sunny Sill',
            lightLevel: LightLevel.partialDirect,
          ),
        );

        final lowId = await db.wishlistDao.createWishlistItem(
          WishlistItemsCompanion.insert(
            speciesKey: const Value('snake_plant'),
            commonName: 'Snake Plant',
            speciesName: 'Dracaena trifasciata',
            priority: Value(WishlistPriority.low.value),
          ),
        );
        final highId = await db.wishlistDao.createWishlistItem(
          WishlistItemsCompanion.insert(
            speciesKey: const Value('alocasia_frydek'),
            commonName: 'Alocasia Frydek',
            speciesName: 'Alocasia micholitziana Frydek',
            targetSpaceId: Value(spaceId),
            priority: Value(WishlistPriority.high.value),
          ),
        );

        final items = await db.wishlistDao.watchWishlistItemsWithSpace().first;
        expect(items.map((e) => e.item.id).toList(), [highId, lowId]);
        expect(items.first.targetSpace?.name, 'Sunny Sill');

        final keys = await db.wishlistDao.watchWishlistSpeciesKeys().first;
        expect(keys, {'snake_plant', 'alocasia_frydek'});

        // Deleting empty target space should succeed and null out targetSpaceId.
        final deleted = await db.spacesDao.deleteSpaceIfEmpty(spaceId);
        expect(deleted, isTrue);

        final refreshed = await db.wishlistDao.getById(highId);
        expect(refreshed?.targetSpaceId, isNull);

        await db.wishlistDao.deleteBySpeciesKey('snake_plant');
        final remainingKeys = await db.wishlistDao
            .watchWishlistSpeciesKeys()
            .first;
        expect(remainingKeys, {'alocasia_frydek'});
      },
    );

    test(
      'HealthDiagnosesDao tracks active -> monitoring -> recovered lifecycle and cascades on plant delete',
      () async {
        final spaceId = await db.spacesDao.createSpace(
          SpacesCompanion.insert(
            name: 'Living Room',
            lightLevel: LightLevel.mediumIndirect,
          ),
        );
        final plantId = await db.plantsDao.createPlant(
          PlantsCompanion.insert(
            spaceId: spaceId,
            nickname: 'Calathea',
            speciesName: 'Goeppertia ornata',
            potMaterial: PotMaterial.ceramic,
            wateringMethod: WateringMethod.topWater,
          ),
        );

        final diagId = await db.healthDiagnosesDao.createDiagnosis(
          HealthDiagnosesCompanion.insert(
            plantId: plantId,
            diagnosisTitle: 'Low Humidity Leaf Crisp',
            causeCategory: const Value('humidity'),
            severity: const Value('mild'),
          ),
        );

        await db.healthDiagnosesDao.updateDiagnosisStatus(
          diagId,
          HealthDiagnosisStatus.monitoring,
        );
        var rows = await db.healthDiagnosesDao
            .watchDiagnosesForPlant(plantId)
            .first;
        expect(rows.single.status, HealthDiagnosisStatus.monitoring);
        expect(rows.single.resolvedAt, isNull);

        final resolvedTime = DateTime(2026, 12, 20, 14, 0);
        await db.healthDiagnosesDao.updateDiagnosisStatus(
          diagId,
          HealthDiagnosisStatus.recovered,
          resolvedAt: resolvedTime,
        );
        rows = await db.healthDiagnosesDao
            .watchDiagnosesForPlant(plantId)
            .first;
        expect(rows.single.status, HealthDiagnosisStatus.recovered);
        expect(rows.single.resolvedAt, resolvedTime);

        // Cascade delete when plant is removed.
        await db.plantsDao.deletePlant(plantId);
        rows = await db.healthDiagnosesDao
            .watchDiagnosesForPlant(plantId)
            .first;
        expect(rows, isEmpty);
      },
    );
  });
}
