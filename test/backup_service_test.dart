import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leafia/core/services/backup_service.dart';
import 'package:leafia/core/services/photo_storage_service.dart';
import 'package:leafia/core/services/soil_mix_validator.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:path/path.dart' as p;

void main() {
  group('BackupService', () {
    late Directory tempDocsDir;
    late File dbFile;
    AppDatabase? openDb;

    AppDatabase openFileDatabase(File file) {
      final db = AppDatabase(NativeDatabase(file));
      openDb = db;
      return db;
    }

    Future<void> closeOpenDatabase() async {
      final current = openDb;
      openDb = null;
      if (current != null) {
        await current.close();
      }
    }

    BackupService createService({
      DateTime Function()? clock,
      Future<File> Function()? databaseFileResolver,
      Future<void> Function(AppDatabase db, File targetFile)? snapshotWriter,
    }) {
      return BackupService(
        documentsDirectoryProvider: () async => tempDocsDir,
        databaseFileResolver: databaseFileResolver,
        snapshotWriter: snapshotWriter,
        clock: clock ?? () => DateTime(2026, 12, 27, 9, 30, 45),
      );
    }

    Uint8List buildZipBytes(List<ArchiveFile> files) {
      final archive = Archive();
      for (final file in files) {
        archive.addFile(file);
      }
      return Uint8List.fromList(ZipEncoder().encode(archive));
    }

    Map<String, Object?> validManifest({
      int formatVersion = BackupService.formatVersion,
      int schemaVersion = 1,
      String appVersion = '1.0.0',
      String exportedAt = '2026-12-27T09:30:45.000',
      int plantCount = 1,
      int photoCount = 0,
    }) {
      return {
        'formatVersion': formatVersion,
        'appVersion': appVersion,
        'schemaVersion': schemaVersion,
        'exportedAt': exportedAt,
        'plantCount': plantCount,
        'photoCount': photoCount,
      };
    }

    Uint8List minimalValidSqliteBytes() {
      final header = utf8.encode('SQLite format 3\u0000');
      return Uint8List.fromList([...header, ...List<int>.filled(84, 0)]);
    }

    setUp(() async {
      tempDocsDir = await Directory.systemTemp.createTemp('leafia_backup_test_');
      dbFile = File(p.join(tempDocsDir.path, BackupService.databaseEntryName));
      openDb = null;
    });

    tearDown(() async {
      await closeOpenDatabase();
      if (tempDocsDir.existsSync()) {
        await tempDocsDir.delete(recursive: true);
      }
    });

    test('full round-trip export, inspect, wipe, and restore preserves SQLite data and photos', () async {
      final fixedTime = DateTime(2026, 12, 27, 14, 5, 9);
      final service = createService(clock: () => fixedTime);
      var db = openFileDatabase(dbFile);

      // Seed relational data: space, soil mix, plants, schedules, growth photos.
      final spaceId = await db.spacesDao.createSpace(
        SpacesCompanion.insert(
          name: 'Shaded Veranda',
          lightLevel: LightLevel.brightIndirect,
          airflowNote: const Value('High Airflow'),
        ),
      );
      final mixId = await db.recipesDao.createSoilMix(
        name: 'Chunky Aroid Mix',
        ingredients: const [
          SoilMixIngredientInput(
            ingredientName: 'Coco Peat',
            percentage: 60,
            colorHex: '#8C5B3C',
          ),
          SoilMixIngredientInput(
            ingredientName: 'Perlite',
            percentage: 40,
            colorHex: '#E5E5E0',
          ),
        ],
      );

      final coverBytes = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 11, 22, 33, 44]);
      final growthBytes = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE1, 55, 66, 77, 88, 99]);
      final photosDir = Directory(
        p.join(tempDocsDir.path, PhotoStorageService.photosSubdir),
      );
      await photosDir.create(recursive: true);
      await File(p.join(photosDir.path, 'cover_monstera.jpg'))
          .writeAsBytes(coverBytes, flush: true);
      await File(p.join(photosDir.path, 'growth_monstera_1.jpg'))
          .writeAsBytes(growthBytes, flush: true);
      // Hidden file should be skipped during export.
      await File(p.join(photosDir.path, '.DS_Store'))
          .writeAsString('ignore-me', flush: true);

      final monsteraId = await db.plantsDao.createPlantWithDefaultSchedule(
        plant: PlantsCompanion.insert(
          spaceId: spaceId,
          soilMixId: Value(mixId),
          nickname: 'Monstera Adansonii',
          speciesName: 'Monstera adansonii',
          coverPhotoPath: const Value('leafia_photos/cover_monstera.jpg'),
          potMaterial: PotMaterial.terracotta,
          potSizeInches: const Value(6.0),
          wateringMethod: WateringMethod.topWater,
        ),
        wateringIntervalDays: 5,
        now: fixedTime,
      );
      await db.careDao.createSchedule(
        CareSchedulesCompanion.insert(
          plantId: monsteraId,
          taskType: CareTaskType.rotate,
          intervalDays: 14,
          nextDueAt: DateTime(2027, 1, 10),
        ),
      );
      await db.plantsDao.addGrowthPhoto(
        GrowthPhotosCompanion.insert(
          plantId: monsteraId,
          filePath: 'leafia_photos/growth_monstera_1.jpg',
          takenAt: Value(DateTime(2026, 12, 20)),
          note: const Value('Unfurling new fenestrated leaf'),
        ),
      );

      await db.plantsDao.createPlant(
        PlantsCompanion.insert(
          spaceId: spaceId,
          nickname: 'Peace Lily',
          speciesName: 'Spathiphyllum wallisii',
          potMaterial: PotMaterial.ceramic,
          wateringMethod: WateringMethod.bottomWater,
        ),
      );

      // Export backup.
      final exportResult = await service.exportBackup(
        db: db,
        appVersion: '1.2.0',
      );

      expect(exportResult.zipFile.existsSync(), isTrue);
      expect(
        p.basename(exportResult.zipFile.path),
        'leafia_backup_20261227_140509.zip',
      );
      expect(exportResult.plantCount, 2);
      expect(exportResult.photoCount, 2);
      expect(exportResult.byteSize, greaterThan(0));
      expect(exportResult.exportedAt, fixedTime);

      // Inspect exported ZIP.
      final inspection = await service.inspectBackup(exportResult.zipFile);
      expect(inspection.zipFile.path, exportResult.zipFile.path);
      expect(inspection.formatVersion, BackupService.formatVersion);
      expect(inspection.schemaVersion, db.schemaVersion);
      expect(inspection.appVersion, '1.2.0');
      expect(inspection.plantCount, 2);
      expect(inspection.photoCount, 2);
      expect(inspection.byteSize, exportResult.byteSize);
      expect(inspection.exportedAt, fixedTime);

      // Mutate and wipe live DB + photos + plant stale WAL/SHM sidecars.
      await db.plantsDao.deletePlant(monsteraId);
      await db.plantsDao.createPlant(
        PlantsCompanion.insert(
          spaceId: spaceId,
          nickname: 'Temporary Mutated Plant',
          speciesName: 'Epipremnum aureum',
          potMaterial: PotMaterial.plastic,
          wateringMethod: WateringMethod.topWater,
        ),
      );
      await File(p.join(photosDir.path, 'cover_monstera.jpg')).delete();
      await File(p.join(photosDir.path, 'growth_monstera_1.jpg'))
          .writeAsBytes([1, 2, 3], flush: true);
      await File(p.join(photosDir.path, 'extra_unsaved_photo.jpg'))
          .writeAsBytes([9, 9, 9], flush: true);

      final walSidecar = File('${dbFile.path}-wal');
      final shmSidecar = File('${dbFile.path}-shm');
      await walSidecar.writeAsBytes([1, 2, 3, 4], flush: true);
      await shmSidecar.writeAsBytes([5, 6, 7, 8], flush: true);

      // Restore backup and verify callback ordering.
      final events = <String>[];
      final restoredInspection = await service.restoreBackup(
        zipFile: exportResult.zipFile,
        closeCurrentDatabase: () async {
          events.add('close');
          await closeOpenDatabase();
        },
        onRestored: () async {
          events.add('restored');
        },
      );

      expect(events, ['close', 'restored']);
      expect(restoredInspection.plantCount, 2);
      expect(restoredInspection.photoCount, 2);
      expect(walSidecar.existsSync(), isFalse);
      expect(shmSidecar.existsSync(), isFalse);

      // Reopen DB and verify full fidelity.
      db = openFileDatabase(dbFile);
      final restoredPlants = await db.plantsDao.watchAllPlants().first;
      expect(
        restoredPlants.map((e) => e.nickname).toList(),
        ['Monstera Adansonii', 'Peace Lily'],
      );

      final restoredMonstera = restoredPlants.firstWhere(
        (e) => e.nickname == 'Monstera Adansonii',
      );
      final restoredSchedules = await db.careDao
          .watchSchedulesForPlant(restoredMonstera.id)
          .first;
      expect(restoredSchedules, hasLength(2));
      expect(
        restoredSchedules.map((s) => s.taskType).toSet(),
        {CareTaskType.water, CareTaskType.rotate},
      );

      final restoredGrowthPhotos = await db.plantsDao
          .watchGrowthPhotosForPlant(restoredMonstera.id)
          .first;
      expect(restoredGrowthPhotos, hasLength(1));
      expect(
        restoredGrowthPhotos.single.note,
        'Unfurling new fenestrated leaf',
      );

      final restoredMixes = await db.recipesDao
          .watchSoilMixesWithIngredients()
          .first;
      expect(restoredMixes, hasLength(1));
      expect(restoredMixes.single.mix.name, 'Chunky Aroid Mix');
      expect(restoredMixes.single.ingredients, hasLength(2));

      // Verify photos are faithfully restored and extra/hidden files are gone.
      final restoredCover = File(p.join(photosDir.path, 'cover_monstera.jpg'));
      final restoredGrowth = File(
        p.join(photosDir.path, 'growth_monstera_1.jpg'),
      );
      final extraPhoto = File(
        p.join(photosDir.path, 'extra_unsaved_photo.jpg'),
      );
      expect(restoredCover.existsSync(), isTrue);
      expect(await restoredCover.readAsBytes(), equals(coverBytes));
      expect(restoredGrowth.existsSync(), isTrue);
      expect(await restoredGrowth.readAsBytes(), equals(growthBytes));
      expect(extraPhoto.existsSync(), isFalse);
    });

    test('restoring a 0-photo backup clears existing live photos', () async {
      final service = createService();
      var db = openFileDatabase(dbFile);

      final spaceId = await db.spacesDao.createSpace(
        SpacesCompanion.insert(
          name: 'Study Desk',
          lightLevel: LightLevel.low,
        ),
      );
      await db.plantsDao.createPlant(
        PlantsCompanion.insert(
          spaceId: spaceId,
          nickname: 'ZZ Plant',
          speciesName: 'Zamioculcas zamiifolia',
          potMaterial: PotMaterial.terracotta,
          wateringMethod: WateringMethod.topWater,
        ),
      );

      final customPath = p.join(tempDocsDir.path, 'exports', 'zero_photos.zip');
      final exported = await service.exportBackup(
        db: db,
        destinationPath: customPath,
      );
      expect(exported.zipFile.path, customPath);
      expect(exported.photoCount, 0);

      // Create a photo after export.
      final photosDir = Directory(
        p.join(tempDocsDir.path, PhotoStorageService.photosSubdir),
      );
      await photosDir.create(recursive: true);
      final stalePhoto = File(p.join(photosDir.path, 'post_backup.jpg'));
      await stalePhoto.writeAsBytes([1, 2, 3, 4], flush: true);
      expect(stalePhoto.existsSync(), isTrue);

      await service.restoreBackup(
        zipFile: exported.zipFile,
        closeCurrentDatabase: closeOpenDatabase,
      );

      expect(stalePhoto.existsSync(), isFalse);
      final remaining = photosDir.existsSync()
          ? photosDir.listSync().whereType<File>().toList()
          : const <File>[];
      expect(remaining, isEmpty);

      db = openFileDatabase(dbFile);
      final plants = await db.plantsDao.watchAllPlants().first;
      expect(plants.map((e) => e.nickname).toList(), ['ZZ Plant']);
    });

    group('validation and security checks', () {
      Future<void> seedLiveState(AppDatabase db) async {
        final spaceId = await db.spacesDao.createSpace(
          SpacesCompanion.insert(
            name: 'Living Room',
            lightLevel: LightLevel.mediumIndirect,
          ),
        );
        await db.plantsDao.createPlant(
          PlantsCompanion.insert(
            spaceId: spaceId,
            nickname: 'Intact Live Plant',
            speciesName: 'Ficus elastica',
            potMaterial: PotMaterial.ceramic,
            wateringMethod: WateringMethod.topWater,
          ),
        );
        final photosDir = Directory(
          p.join(tempDocsDir.path, PhotoStorageService.photosSubdir),
        );
        await photosDir.create(recursive: true);
        await File(p.join(photosDir.path, 'live_photo.jpg'))
            .writeAsBytes([42, 43, 44], flush: true);
      }

      Future<void> expectLiveStateUntouched(AppDatabase db) async {
        final plants = await db.plantsDao.watchAllPlants().first;
        expect(plants.map((e) => e.nickname).toList(), ['Intact Live Plant']);
        final livePhoto = File(
          p.join(
            tempDocsDir.path,
            PhotoStorageService.photosSubdir,
            'live_photo.jpg',
          ),
        );
        expect(livePhoto.existsSync(), isTrue);
        expect(await livePhoto.readAsBytes(), equals([42, 43, 44]));
      }

      test('rejects missing and corrupt non-ZIP files without touching live DB', () async {
        final service = createService();
        final db = openFileDatabase(dbFile);
        await seedLiveState(db);

        var closeCalled = false;
        final missingFile = File(p.join(tempDocsDir.path, 'missing.zip'));
        await expectLater(
          () => service.inspectBackup(missingFile),
          throwsA(isA<BackupException>()),
        );

        final corruptFile = File(p.join(tempDocsDir.path, 'corrupt.zip'));
        await corruptFile.writeAsString('definitely not a zip archive', flush: true);

        await expectLater(
          () => service.inspectBackup(corruptFile),
          throwsA(isA<BackupException>()),
        );
        await expectLater(
          () => service.restoreBackup(
            zipFile: corruptFile,
            closeCurrentDatabase: () async {
              closeCalled = true;
            },
          ),
          throwsA(isA<BackupException>()),
        );

        expect(closeCalled, isFalse);
        await expectLiveStateUntouched(db);
      });

      test('rejects ZIP missing manifest.json or unsupported formatVersion', () async {
        final service = createService();
        final db = openFileDatabase(dbFile);
        await seedLiveState(db);

        final noManifestZip = File(p.join(tempDocsDir.path, 'no_manifest.zip'));
        await noManifestZip.writeAsBytes(
          buildZipBytes([
            ArchiveFile.bytes(
              BackupService.databaseEntryName,
              minimalValidSqliteBytes(),
            ),
          ]),
          flush: true,
        );

        var closeCalled = false;
        await expectLater(
          () => service.restoreBackup(
            zipFile: noManifestZip,
            closeCurrentDatabase: () async {
              closeCalled = true;
            },
          ),
          throwsA(isA<BackupException>()),
        );
        expect(closeCalled, isFalse);

        final badVersionZip = File(p.join(tempDocsDir.path, 'bad_version.zip'));
        await badVersionZip.writeAsBytes(
          buildZipBytes([
            ArchiveFile.bytes(
              BackupService.manifestEntryName,
              utf8.encode(jsonEncode(validManifest(formatVersion: 99))),
            ),
            ArchiveFile.bytes(
              BackupService.databaseEntryName,
              minimalValidSqliteBytes(),
            ),
          ]),
          flush: true,
        );

        await expectLater(
          () => service.inspectBackup(badVersionZip),
          throwsA(isA<BackupException>()),
        );
        await expectLiveStateUntouched(db);
      });

      test('rejects ZIP with missing or invalid SQLite header without touching live DB', () async {
        final service = createService();
        final db = openFileDatabase(dbFile);
        await seedLiveState(db);

        final invalidDbZip = File(p.join(tempDocsDir.path, 'invalid_db.zip'));
        await invalidDbZip.writeAsBytes(
          buildZipBytes([
            ArchiveFile.bytes(
              BackupService.manifestEntryName,
              utf8.encode(jsonEncode(validManifest())),
            ),
            ArchiveFile.bytes(
              BackupService.databaseEntryName,
              utf8.encode('NOT_A_VALID_SQLITE_HEADER_BYTES'),
            ),
          ]),
          flush: true,
        );

        var closeCalled = false;
        await expectLater(
          () => service.inspectBackup(invalidDbZip),
          throwsA(isA<BackupException>()),
        );
        await expectLater(
          () => service.restoreBackup(
            zipFile: invalidDbZip,
            closeCurrentDatabase: () async {
              closeCalled = true;
            },
          ),
          throwsA(isA<BackupException>()),
        );

        expect(closeCalled, isFalse);
        await expectLiveStateUntouched(db);
      });

      test('rejects ZIP containing path-traversal, absolute, backslash, or symlink entries', () async {
        final service = createService();
        final db = openFileDatabase(dbFile);
        await seedLiveState(db);

        final maliciousCases = <String, ArchiveFile>{
          'parent_traversal': ArchiveFile.bytes('../evil.txt', [1, 2, 3]),
          'nested_traversal': ArchiveFile.bytes(
            'leafia_photos/../../evil.txt',
            [1, 2, 3],
          ),
          'absolute_posix': ArchiveFile.bytes('/etc/passwd', [1, 2, 3]),
          'windows_backslash': ArchiveFile.bytes(r'..\evil.txt', [1, 2, 3]),
          'windows_drive': ArchiveFile.bytes('C:/evil.txt', [1, 2, 3]),
          'symlink_escape': ArchiveFile.symlink(
            'leafia_photos/link.jpg',
            '../../outside.jpg',
          ),
        };

        var closeCalled = false;
        for (final entry in maliciousCases.entries) {
          final badZip = File(p.join(tempDocsDir.path, '${entry.key}.zip'));
          await badZip.writeAsBytes(
            buildZipBytes([
              ArchiveFile.bytes(
                BackupService.manifestEntryName,
                utf8.encode(jsonEncode(validManifest())),
              ),
              ArchiveFile.bytes(
                BackupService.databaseEntryName,
                minimalValidSqliteBytes(),
              ),
              entry.value,
            ]),
            flush: true,
          );

          await expectLater(
            () => service.restoreBackup(
              zipFile: badZip,
              closeCurrentDatabase: () async {
                closeCalled = true;
              },
            ),
            throwsA(
              isA<BackupException>().having(
                (e) => e.message,
                'message',
                'Backup archive contains unsafe file paths.',
              ),
            ),
            reason: 'Expected ${entry.key} to be rejected as unsafe',
          );
        }

        expect(closeCalled, isFalse);
        await expectLiveStateUntouched(db);
      });
    });

    test('listLocalBackups sorts newest-first and deleteLocalBackup removes entry', () async {
      var currentTime = DateTime(2026, 12, 25, 8, 0, 0);
      final service = createService(clock: () => currentTime);
      final db = openFileDatabase(dbFile);

      // Before any backups exist, listing returns empty.
      expect(await service.listLocalBackups(), isEmpty);

      // Export 3 backups at different times and set explicit modified timestamps.
      final first = await service.exportBackup(db: db);
      await first.zipFile.setLastModified(DateTime(2026, 12, 25, 8, 0, 0));

      currentTime = DateTime(2026, 12, 26, 12, 15, 30);
      final second = await service.exportBackup(db: db);
      await second.zipFile.setLastModified(DateTime(2026, 12, 26, 12, 15, 30));

      currentTime = DateTime(2026, 12, 27, 19, 45, 0);
      final third = await service.exportBackup(db: db);
      await third.zipFile.setLastModified(DateTime(2026, 12, 27, 19, 45, 0));

      // Non-zip and hidden files in leafia_backups/ should be ignored.
      final backupsDir = await service.resolveBackupsDirectory();
      await File(p.join(backupsDir.path, 'notes.txt'))
          .writeAsString('ignore', flush: true);
      await File(p.join(backupsDir.path, '.hidden.zip'))
          .writeAsBytes([1, 2, 3], flush: true);

      final listed = await service.listLocalBackups();
      expect(listed.map((e) => e.fileName).toList(), [
        'leafia_backup_20261227_194500.zip',
        'leafia_backup_20261226_121530.zip',
        'leafia_backup_20261225_080000.zip',
      ]);
      expect(listed.first.byteSize, third.byteSize);

      // Delete newest backup and confirm remaining order.
      await service.deleteLocalBackup(listed.first.zipFile);
      expect(third.zipFile.existsSync(), isFalse);

      // Deleting an already-removed file is a safe no-op.
      await service.deleteLocalBackup(third.zipFile);

      final afterDelete = await service.listLocalBackups();
      expect(afterDelete.map((e) => e.fileName).toList(), [
        'leafia_backup_20261226_121530.zip',
        'leafia_backup_20261225_080000.zip',
      ]);
    });

    test('supports custom databaseFileResolver and snapshotWriter', () async {
      final customDbDir = Directory(p.join(tempDocsDir.path, 'custom_db'));
      await customDbDir.create(recursive: true);
      final customDbFile = File(p.join(customDbDir.path, 'custom_leafia.sqlite'));

      var snapshotWriterCalled = false;
      final service = createService(
        databaseFileResolver: () async => customDbFile,
        snapshotWriter: (db, targetFile) async {
          snapshotWriterCalled = true;
          await customDbFile.copy(targetFile.path);
        },
      );

      expect((await service.resolveDatabaseFile()).path, customDbFile.path);

      var db = openFileDatabase(customDbFile);
      final spaceId = await db.spacesDao.createSpace(
        SpacesCompanion.insert(
          name: 'Balcony',
          lightLevel: LightLevel.partialDirect,
        ),
      );
      await db.plantsDao.createPlant(
        PlantsCompanion.insert(
          spaceId: spaceId,
          nickname: 'Jade Plant',
          speciesName: 'Crassula ovata',
          potMaterial: PotMaterial.terracotta,
          wateringMethod: WateringMethod.topWater,
        ),
      );

      final exported = await service.exportBackup(db: db);
      expect(snapshotWriterCalled, isTrue);
      expect(exported.plantCount, 1);

      await db.plantsDao.deletePlant(
        (await db.plantsDao.watchAllPlants().first).single.id,
      );
      expect(await db.plantsDao.watchAllPlants().first, isEmpty);

      await service.restoreBackup(
        zipFile: exported.zipFile,
        closeCurrentDatabase: closeOpenDatabase,
      );

      db = openFileDatabase(customDbFile);
      final restored = await db.plantsDao.watchAllPlants().first;
      expect(restored.map((e) => e.nickname).toList(), ['Jade Plant']);
    });
  });
}
