import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leafia/core/services/photo_storage_service.dart';
import 'package:leafia/core/services/soil_mix_validator.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:leafia/data/seed/starter_plants_library.dart';
import 'package:path/path.dart' as p;

void main() {
  group('StarterPlantsLibrary', () {
    test('contains 40 unique non-empty houseplants with valid defaults', () {
      const plants = StarterPlantsLibrary.all;
      expect(plants, hasLength(40));

      final seenCommonNames = <String>{};
      for (final plant in plants) {
        final trimmedCommon = plant.commonName.trim();
        final trimmedSpecies = plant.speciesName.trim();
        final trimmedTip = plant.careTip.trim();

        expect(trimmedCommon, isNotEmpty);
        expect(trimmedSpecies, isNotEmpty);
        expect(trimmedTip, isNotEmpty);
        expect(
          plant.defaultWateringDays,
          greaterThanOrEqualTo(1),
          reason: '${plant.commonName} should have defaultWateringDays >= 1',
        );
        expect(
          plant.defaultPotSizeInches,
          greaterThan(0),
          reason: '${plant.commonName} should have positive pot size',
        );
        expect(
          seenCommonNames.add(trimmedCommon.toLowerCase()),
          isTrue,
          reason: 'Duplicate commonName found: ${plant.commonName}',
        );
      }
      expect(seenCommonNames, hasLength(40));
    });

    test('search returns full library for blank queries', () {
      expect(StarterPlantsLibrary.search(''), hasLength(40));
      expect(StarterPlantsLibrary.search('   '), hasLength(40));
    });

    test('search matches commonName and speciesName case-insensitively', () {
      final byCommon = StarterPlantsLibrary.search('  MONSTERA ');
      expect(byCommon.map((e) => e.commonName), containsAll([
        'Monstera Deliciosa',
        'Monstera Adansonii',
      ]));

      final bySpecies = StarterPlantsLibrary.search('zAmIoCuLcAs');
      expect(bySpecies, hasLength(1));
      expect(bySpecies.single.commonName, 'ZZ Plant');

      final byGenus = StarterPlantsLibrary.search('EPIPREMNUM');
      expect(byGenus.map((e) => e.commonName), containsAll([
        'Golden Pothos',
        'Marble Queen Pothos',
      ]));

      expect(StarterPlantsLibrary.search('definitely-not-a-plant-xyz'), isEmpty);
    });
  });

  group('PhotoStorageService', () {
    late Directory tempDir;
    late PhotoStorageService storage;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('leafia_photo_test_');
      storage = PhotoStorageService(
        documentsDirectoryProvider: () async => tempDir,
        enableCompression: false,
      );
    });

    tearDown(() async {
      if (tempDir.existsSync()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('savePhoto stores file in leafia_photos/, resolves, and deletes', () async {
      final sourceFile = File(p.join(tempDir.path, 'source_cover.jpg'));
      final sourceBytes = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 1, 2, 3]);
      await sourceFile.writeAsBytes(sourceBytes, flush: true);

      final relativePath = await storage.savePhoto(sourceFile, prefix: 'cover');

      expect(p.isAbsolute(relativePath), isFalse);
      expect(relativePath, startsWith('${PhotoStorageService.photosSubdir}/cover_'));
      expect(relativePath, endsWith('.jpg'));

      final resolved = await storage.resolveFile(relativePath);
      expect(resolved.existsSync(), isTrue);
      expect(resolved.path, p.join(tempDir.path, relativePath));
      expect(await resolved.readAsBytes(), equals(sourceBytes));

      final syncResolved = storage.resolveFileSync(
        relativePath,
        baseDirPath: tempDir.path,
      );
      expect(syncResolved.path, resolved.path);
      expect(syncResolved.existsSync(), isTrue);

      await storage.deletePhoto(relativePath);
      expect(resolved.existsSync(), isFalse);
    });

    test('savePhotoBytes writes bytes into leafia_photos/, resolves, and deletes', () async {
      final rawBytes = Uint8List.fromList([10, 20, 30, 40, 50, 60]);

      final relativePath = await storage.savePhotoBytes(
        rawBytes,
        prefix: 'journal',
      );

      expect(p.isAbsolute(relativePath), isFalse);
      expect(
        relativePath,
        startsWith('${PhotoStorageService.photosSubdir}/journal_'),
      );
      expect(relativePath, endsWith('.jpg'));

      final resolved = await storage.resolveFile(relativePath);
      expect(resolved.existsSync(), isTrue);
      expect(await resolved.readAsBytes(), equals(rawBytes));

      await storage.deletePhoto(relativePath);
      expect(resolved.existsSync(), isFalse);
    });

    test('resolveFile keeps absolute paths and deletePhoto ignores missing paths', () async {
      final absoluteFile = File(p.join(tempDir.path, 'legacy.jpg'));
      await absoluteFile.writeAsBytes([9, 8, 7], flush: true);

      final resolved = await storage.resolveFile(absoluteFile.path);
      expect(resolved.path, absoluteFile.path);
      expect(resolved.existsSync(), isTrue);

      await storage.deletePhoto('');
      await storage.deletePhoto('   ');
      await storage.deletePhoto('leafia_photos/does_not_exist.jpg');
      await storage.deletePhoto(absoluteFile.path);
      expect(absoluteFile.existsSync(), isFalse);
    });
  });

  group('PlantsDao', () {
    late AppDatabase db;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
    });

    tearDown(() async {
      await db.close();
    });

    test('createPlantWithDefaultSchedule creates plant and active water schedule', () async {
      final spaceId = await db.spacesDao.createSpace(
        SpacesCompanion.insert(
          name: 'East Window',
          lightLevel: LightLevel.brightIndirect,
        ),
      );

      final now = DateTime(2026, 12, 10, 15, 45);
      final plantWithScheduleId = await db.plantsDao.createPlantWithDefaultSchedule(
        plant: PlantsCompanion.insert(
          spaceId: spaceId,
          nickname: 'Monstera',
          speciesName: 'Monstera deliciosa',
          potMaterial: PotMaterial.terracotta,
          wateringMethod: WateringMethod.topWater,
        ),
        wateringIntervalDays: 7,
        now: now,
      );

      final savedPlant = await db.plantsDao
          .watchPlantById(plantWithScheduleId)
          .first;
      expect(savedPlant, isNotNull);
      expect(savedPlant!.nickname, 'Monstera');
      expect(savedPlant.status, PlantStatus.thriving);

      final schedules = await db.careDao
          .watchSchedulesForPlant(plantWithScheduleId)
          .first;
      expect(schedules, hasLength(1));
      final waterSchedule = schedules.single;
      expect(waterSchedule.taskType, CareTaskType.water);
      expect(waterSchedule.intervalDays, 7);
      expect(waterSchedule.adaptiveEnabled, isTrue);
      expect(waterSchedule.isActive, isTrue);
      expect(waterSchedule.nextDueAt, DateTime(2026, 12, 17));

      // Omitting wateringIntervalDays creates only the plant without a schedule.
      final plantNoScheduleId = await db.plantsDao.createPlantWithDefaultSchedule(
        plant: PlantsCompanion.insert(
          spaceId: spaceId,
          nickname: 'ZZ',
          speciesName: 'Zamioculcas zamiifolia',
          potMaterial: PotMaterial.ceramic,
          wateringMethod: WateringMethod.topWater,
        ),
        now: now,
      );
      final noSchedules = await db.careDao
          .watchSchedulesForPlant(plantNoScheduleId)
          .first;
      expect(noSchedules, isEmpty);
    });

    test('watchPlantSummaries joins space, soilMix, and active water schedule', () async {
      final verandaId = await db.spacesDao.createSpace(
        SpacesCompanion.insert(
          name: 'Shaded Veranda',
          lightLevel: LightLevel.brightIndirect,
        ),
      );
      final deskId = await db.spacesDao.createSpace(
        SpacesCompanion.insert(
          name: 'Study Desk',
          lightLevel: LightLevel.low,
        ),
      );

      final aroidMixId = await db.recipesDao.createSoilMix(
        name: 'Chunky Aroid Mix',
        ingredients: const [
          SoilMixIngredientInput(
            ingredientName: 'Orchid Bark',
            percentage: 60,
            colorHex: '#6E4C36',
          ),
          SoilMixIngredientInput(
            ingredientName: 'Perlite',
            percentage: 40,
            colorHex: '#E5E5E0',
          ),
        ],
      );

      final now = DateTime(2026, 12, 10, 8, 30);
      final lilyId = await db.plantsDao.createPlantWithDefaultSchedule(
        plant: PlantsCompanion.insert(
          spaceId: verandaId,
          soilMixId: Value(aroidMixId),
          nickname: 'A Peace Lily',
          speciesName: 'Spathiphyllum wallisii',
          potMaterial: PotMaterial.ceramic,
          wateringMethod: WateringMethod.bottomWater,
        ),
        wateringIntervalDays: 4,
        now: now,
      );
      // Add an extra non-water schedule to verify no duplicate summary rows.
      await db.careDao.createSchedule(
        CareSchedulesCompanion.insert(
          plantId: lilyId,
          taskType: CareTaskType.rotate,
          intervalDays: 14,
          nextDueAt: DateTime(2026, 12, 12),
        ),
      );

      final snakeId = await db.plantsDao.createPlant(
        PlantsCompanion.insert(
          spaceId: deskId,
          nickname: 'B Snake Plant',
          speciesName: 'Dracaena trifasciata',
          potMaterial: PotMaterial.terracotta,
          wateringMethod: WateringMethod.topWater,
        ),
      );
      // Inactive water schedule should not appear as nextWaterSchedule.
      await db.careDao.createSchedule(
        CareSchedulesCompanion.insert(
          plantId: snakeId,
          taskType: CareTaskType.water,
          intervalDays: 14,
          nextDueAt: DateTime(2026, 12, 24),
          isActive: const Value(false),
        ),
      );

      final summaries = await db.plantsDao.watchPlantSummaries().first;
      expect(summaries, hasLength(2));

      final lilySummary = summaries[0];
      expect(lilySummary.plant.id, lilyId);
      expect(lilySummary.space.id, verandaId);
      expect(lilySummary.space.name, 'Shaded Veranda');
      expect(lilySummary.soilMix?.id, aroidMixId);
      expect(lilySummary.soilMix?.name, 'Chunky Aroid Mix');
      expect(lilySummary.nextWaterSchedule, isNotNull);
      expect(lilySummary.nextWaterSchedule!.taskType, CareTaskType.water);
      expect(lilySummary.nextWaterSchedule!.nextDueAt, DateTime(2026, 12, 14));

      final snakeSummary = summaries[1];
      expect(snakeSummary.plant.id, snakeId);
      expect(snakeSummary.space.id, deskId);
      expect(snakeSummary.soilMix, isNull);
      expect(snakeSummary.nextWaterSchedule, isNull);
    });

    test('watchPlantPassport returns schedules, fertilizersById, and ordered growthPhotos', () async {
      expect(await db.plantsDao.watchPlantPassport(9999).first, isNull);

      final spaceId = await db.spacesDao.createSpace(
        SpacesCompanion.insert(
          name: 'Bright Balcony',
          lightLevel: LightLevel.partialDirect,
        ),
      );
      final mixId = await db.recipesDao.createSoilMix(
        name: 'Aroid Mix',
        ingredients: const [
          SoilMixIngredientInput(
            ingredientName: 'Coco Peat',
            percentage: 100,
            colorHex: '#8C5B3C',
          ),
        ],
      );
      final fertId = await db.recipesDao.createFertilizer(
        FertilizersCompanion.insert(
          name: 'Balanced Liquid 10-10-10',
          npkRatio: const Value('10-10-10'),
          defaultDilution: const Value('5ml per L'),
        ),
      );

      final plantId = await db.plantsDao.createPlant(
        PlantsCompanion.insert(
          spaceId: spaceId,
          soilMixId: Value(mixId),
          nickname: 'Rubber Tree',
          speciesName: 'Ficus elastica',
          potMaterial: PotMaterial.ceramic,
          wateringMethod: WateringMethod.topWater,
        ),
      );

      // Create schedules out of order: rotate (Dec 20), fertilize (Dec 12), water (Dec 15).
      await db.careDao.createSchedule(
        CareSchedulesCompanion.insert(
          plantId: plantId,
          taskType: CareTaskType.rotate,
          intervalDays: 14,
          nextDueAt: DateTime(2026, 12, 20),
        ),
      );
      await db.careDao.createSchedule(
        CareSchedulesCompanion.insert(
          plantId: plantId,
          taskType: CareTaskType.fertilize,
          intervalDays: 30,
          nextDueAt: DateTime(2026, 12, 12),
          fertilizerId: Value(fertId),
        ),
      );
      await db.careDao.createSchedule(
        CareSchedulesCompanion.insert(
          plantId: plantId,
          taskType: CareTaskType.water,
          intervalDays: 8,
          nextDueAt: DateTime(2026, 12, 15),
        ),
      );

      // Insert growth photos out of chronological order.
      await db.plantsDao.addGrowthPhoto(
        GrowthPhotosCompanion.insert(
          plantId: plantId,
          filePath: 'leafia_photos/growth_3.jpg',
          takenAt: Value(DateTime(2026, 12, 10)),
          note: const Value('Third leaf'),
        ),
      );
      await db.plantsDao.addGrowthPhoto(
        GrowthPhotosCompanion.insert(
          plantId: plantId,
          filePath: 'leafia_photos/growth_1.jpg',
          takenAt: Value(DateTime(2026, 10, 1)),
          note: const Value('Day one'),
        ),
      );
      await db.plantsDao.addGrowthPhoto(
        GrowthPhotosCompanion.insert(
          plantId: plantId,
          filePath: 'leafia_photos/growth_2.jpg',
          takenAt: Value(DateTime(2026, 11, 5)),
          note: const Value('Second leaf'),
        ),
      );

      final passport = await db.plantsDao.watchPlantPassport(plantId).first;
      expect(passport, isNotNull);
      expect(passport!.plant.id, plantId);
      expect(passport.space.name, 'Bright Balcony');
      expect(passport.soilMix?.name, 'Aroid Mix');

      // Water schedule is sorted first, followed by remaining schedules by nextDueAt.
      expect(
        passport.schedules.map((s) => s.taskType).toList(),
        [CareTaskType.water, CareTaskType.fertilize, CareTaskType.rotate],
      );
      expect(passport.primaryWaterSchedule?.taskType, CareTaskType.water);
      // Earliest active schedule overall is fertilize on Dec 12.
      expect(passport.nextDueSchedule?.taskType, CareTaskType.fertilize);

      expect(passport.fertilizersById.keys, [fertId]);
      expect(
        passport.fertilizersById[fertId]?.name,
        'Balanced Liquid 10-10-10',
      );

      // Growth photos are sorted ascending by takenAt.
      expect(
        passport.growthPhotos.map((p) => p.filePath).toList(),
        [
          'leafia_photos/growth_1.jpg',
          'leafia_photos/growth_2.jpg',
          'leafia_photos/growth_3.jpg',
        ],
      );
    });

    test('updatePlantStatus persists status transitions', () async {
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
          potMaterial: PotMaterial.nursery,
          wateringMethod: WateringMethod.topWater,
        ),
      );

      expect(
        (await db.plantsDao.watchPlantById(plantId).first)?.status,
        PlantStatus.thriving,
      );

      await db.plantsDao.updatePlantStatus(plantId, PlantStatus.quarantined);
      expect(
        (await db.plantsDao.watchPlantById(plantId).first)?.status,
        PlantStatus.quarantined,
      );

      await db.plantsDao.updatePlantStatus(plantId, PlantStatus.needsAttention);
      expect(
        (await db.plantsDao.watchPlantById(plantId).first)?.status,
        PlantStatus.needsAttention,
      );
    });
  });

  group('SpacesDao', () {
    late AppDatabase db;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
    });

    tearDown(() async {
      await db.close();
    });

    test('watchSpacesWithCounts returns accurate plant counts per space', () async {
      final emptySpaceId = await db.spacesDao.createSpace(
        SpacesCompanion.insert(
          name: 'Bedroom Shelf',
          lightLevel: LightLevel.low,
          sortOrder: const Value(0),
        ),
      );
      final busySpaceId = await db.spacesDao.createSpace(
        SpacesCompanion.insert(
          name: 'Shaded Veranda',
          lightLevel: LightLevel.brightIndirect,
          sortOrder: const Value(1),
        ),
      );

      await db.plantsDao.createPlant(
        PlantsCompanion.insert(
          spaceId: busySpaceId,
          nickname: 'Pothos',
          speciesName: 'Epipremnum aureum',
          potMaterial: PotMaterial.terracotta,
          wateringMethod: WateringMethod.topWater,
        ),
      );
      final fernId = await db.plantsDao.createPlant(
        PlantsCompanion.insert(
          spaceId: busySpaceId,
          nickname: 'Boston Fern',
          speciesName: 'Nephrolepis exaltata',
          potMaterial: PotMaterial.selfWatering,
          wateringMethod: WateringMethod.topWater,
        ),
      );

      final initialCounts = await db.spacesDao.watchSpacesWithCounts().first;
      expect(initialCounts, hasLength(2));
      expect(initialCounts[0].space.id, emptySpaceId);
      expect(initialCounts[0].plantCount, 0);
      expect(initialCounts[1].space.id, busySpaceId);
      expect(initialCounts[1].plantCount, 2);

      await db.plantsDao.deletePlant(fernId);
      final updatedCounts = await db.spacesDao.watchSpacesWithCounts().first;
      expect(updatedCounts[1].plantCount, 1);
    });

    test('deleteSpaceIfEmpty refuses non-empty spaces and deletes empty ones', () async {
      final occupiedId = await db.spacesDao.createSpace(
        SpacesCompanion.insert(
          name: 'Sunny Sill',
          lightLevel: LightLevel.partialDirect,
        ),
      );
      final emptyId = await db.spacesDao.createSpace(
        SpacesCompanion.insert(
          name: 'Spare Corner',
          lightLevel: LightLevel.low,
        ),
      );

      final plantId = await db.plantsDao.createPlant(
        PlantsCompanion.insert(
          spaceId: occupiedId,
          nickname: 'Aloe',
          speciesName: 'Aloe barbadensis miller',
          potMaterial: PotMaterial.terracotta,
          wateringMethod: WateringMethod.topWater,
        ),
      );

      expect(await db.spacesDao.deleteSpaceIfEmpty(occupiedId), isFalse);
      expect(await db.spacesDao.getSpaceById(occupiedId), isNotNull);

      expect(await db.spacesDao.deleteSpaceIfEmpty(emptyId), isTrue);
      expect(await db.spacesDao.getSpaceById(emptyId), isNull);

      // Deleting a non-existent space returns false.
      expect(await db.spacesDao.deleteSpaceIfEmpty(emptyId), isFalse);

      // Once the last plant is removed, the space can be deleted.
      await db.plantsDao.deletePlant(plantId);
      expect(await db.spacesDao.deleteSpaceIfEmpty(occupiedId), isTrue);
      expect(await db.spacesDao.getSpaceById(occupiedId), isNull);
    });

    test('reorderSpaces updates sortOrder for watchAllSpaces and watchSpacesWithCounts', () async {
      final firstId = await db.spacesDao.createSpace(
        SpacesCompanion.insert(
          name: 'Alpha',
          lightLevel: LightLevel.low,
          sortOrder: const Value(0),
        ),
      );
      final secondId = await db.spacesDao.createSpace(
        SpacesCompanion.insert(
          name: 'Beta',
          lightLevel: LightLevel.mediumIndirect,
          sortOrder: const Value(1),
        ),
      );
      final thirdId = await db.spacesDao.createSpace(
        SpacesCompanion.insert(
          name: 'Gamma',
          lightLevel: LightLevel.brightIndirect,
          sortOrder: const Value(2),
        ),
      );

      await db.spacesDao.reorderSpaces([thirdId, firstId, secondId]);

      final spaces = await db.spacesDao.watchAllSpaces().first;
      expect(spaces.map((s) => s.id).toList(), [thirdId, firstId, secondId]);
      expect(spaces.map((s) => s.sortOrder).toList(), [0, 1, 2]);

      final counted = await db.spacesDao.watchSpacesWithCounts().first;
      expect(counted.map((s) => s.space.id).toList(), [
        thirdId,
        firstId,
        secondId,
      ]);
      expect(counted.map((s) => s.space.sortOrder).toList(), [0, 1, 2]);
    });
  });
}
