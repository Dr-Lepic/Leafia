import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leafia/core/services/soil_mix_validator.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:leafia/data/providers/database_providers.dart';
import 'package:leafia/data/seed/demo_seed.dart';
import 'package:leafia/features/plants/widgets/add_edit_plant_sheet.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final fixedNow = DateTime(2026, 12, 10, 9, 30);
  final fixedToday = DateTime(2026, 12, 10);

  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  AppDatabase createMemoryDb() {
    return AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
  }

  group('Milestone 4 DAOs & DemoSeed', () {
    late AppDatabase db;

    setUp(() {
      db = createMemoryDb();
    });

    tearDown(() async {
      await db.close();
    });

    test(
      'watchSoilMixesWithIngredients computes and updates plantCount reactively',
      () async {
        final spaceId = await db.spacesDao.createSpace(
          SpacesCompanion.insert(
            name: 'Veranda',
            lightLevel: LightLevel.brightIndirect,
          ),
        );

        final aroidMixId = await db.recipesDao.createSoilMix(
          name: 'Chunky Aroid Mix',
          ingredients: const [
            SoilMixIngredientInput(
              ingredientName: 'Coco Peat',
              percentage: 60,
              colorHex: '#C86D51',
            ),
            SoilMixIngredientInput(
              ingredientName: 'Perlite',
              percentage: 40,
              colorHex: '#E3E3DE',
            ),
          ],
        );

        final desertMixId = await db.recipesDao.createSoilMix(
          name: 'Desert Mix',
          ingredients: const [
            SoilMixIngredientInput(
              ingredientName: 'Coarse Sand',
              percentage: 100,
              colorHex: '#E09624',
            ),
          ],
        );

        final initialMixes = await db.recipesDao
            .watchSoilMixesWithIngredients()
            .first;
        expect(initialMixes.length, 2);
        expect(initialMixes[0].mix.id, aroidMixId);
        expect(initialMixes[0].plantCount, 0);
        expect(initialMixes[1].mix.id, desertMixId);
        expect(initialMixes[1].plantCount, 0);

        final emissions = <Map<int, int>>[];
        final sub = db.recipesDao.watchSoilMixesWithIngredients().listen((
          items,
        ) {
          emissions.add({for (final item in items) item.mix.id: item.plantCount});
        });
        addTearDown(sub.cancel);

        await Future<void>.delayed(const Duration(milliseconds: 20));

        final plant1 = await db.plantsDao.createPlant(
          PlantsCompanion.insert(
            spaceId: spaceId,
            soilMixId: Value(aroidMixId),
            nickname: 'Monstera',
            speciesName: 'Monstera adansonii',
            potMaterial: PotMaterial.terracotta,
            wateringMethod: WateringMethod.topWater,
          ),
        );
        await db.plantsDao.createPlant(
          PlantsCompanion.insert(
            spaceId: spaceId,
            soilMixId: Value(aroidMixId),
            nickname: 'Pothos',
            speciesName: 'Epipremnum aureum',
            potMaterial: PotMaterial.ceramic,
            wateringMethod: WateringMethod.topWater,
          ),
        );

        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(emissions.last[aroidMixId], 2);
        expect(emissions.last[desertMixId], 0);

        // Reassign plant1 to desertMixId.
        await db.plantsDao.updatePlantFields(
          plant1,
          PlantsCompanion(soilMixId: Value(desertMixId)),
        );
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(emissions.last[aroidMixId], 1);
        expect(emissions.last[desertMixId], 1);

        // Clear soilMixId on plant1.
        await db.plantsDao.updatePlantFields(
          plant1,
          const PlantsCompanion(soilMixId: Value(null)),
        );
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(emissions.last[aroidMixId], 1);
        expect(emissions.last[desertMixId], 0);
      },
    );

    test(
      'watchFertilizerSummaries aggregates distinct active plants, latest log, and typical interval',
      () async {
        final spaceId = await db.spacesDao.createSpace(
          SpacesCompanion.insert(
            name: 'Living Room',
            lightLevel: LightLevel.mediumIndirect,
          ),
        );
        final plantA = await db.plantsDao.createPlant(
          PlantsCompanion.insert(
            spaceId: spaceId,
            nickname: 'Calathea',
            speciesName: 'Calathea ornata',
            potMaterial: PotMaterial.nursery,
            wateringMethod: WateringMethod.topWater,
          ),
        );
        final plantB = await db.plantsDao.createPlant(
          PlantsCompanion.insert(
            spaceId: spaceId,
            nickname: 'Peace Lily',
            speciesName: 'Spathiphyllum',
            potMaterial: PotMaterial.ceramic,
            wateringMethod: WateringMethod.topWater,
          ),
        );
        final plantC = await db.plantsDao.createPlant(
          PlantsCompanion.insert(
            spaceId: spaceId,
            nickname: 'Pothos',
            speciesName: 'Epipremnum aureum',
            potMaterial: PotMaterial.terracotta,
            wateringMethod: WateringMethod.topWater,
          ),
        );

        final npkId = await db.recipesDao.createFertilizer(
          FertilizersCompanion.insert(
            name: 'Balanced NPK',
            npkRatio: const Value('10-10-10'),
          ),
        );
        final humusId = await db.recipesDao.createFertilizer(
          FertilizersCompanion.insert(name: 'Liquid Humus'),
        );

        // Two active schedules for plantA (should count as 1 distinct plant),
        // one active for plantB (mode interval = 14), and one inactive for plantC.
        await db.careDao.createSchedule(
          CareSchedulesCompanion.insert(
            plantId: plantA,
            taskType: CareTaskType.fertilize,
            intervalDays: 14,
            fertilizerId: Value(npkId),
            nextDueAt: fixedToday,
          ),
        );
        await db.careDao.createSchedule(
          CareSchedulesCompanion.insert(
            plantId: plantA,
            taskType: CareTaskType.fertilize,
            intervalDays: 21,
            fertilizerId: Value(npkId),
            nextDueAt: fixedToday,
          ),
        );
        await db.careDao.createSchedule(
          CareSchedulesCompanion.insert(
            plantId: plantB,
            taskType: CareTaskType.fertilize,
            intervalDays: 14,
            fertilizerId: Value(npkId),
            nextDueAt: fixedToday,
          ),
        );
        await db.careDao.createSchedule(
          CareSchedulesCompanion.insert(
            plantId: plantC,
            taskType: CareTaskType.fertilize,
            intervalDays: 30,
            fertilizerId: Value(npkId),
            isActive: const Value(false),
            nextDueAt: fixedToday,
          ),
        );

        final olderFeed = DateTime(2026, 12, 1, 9, 0);
        final latestFeed = DateTime(2026, 12, 8, 10, 0);
        final snoozedFeed = DateTime(2026, 12, 9, 10, 0);

        await db.into(db.careLogs).insert(
          CareLogsCompanion.insert(
            plantId: plantA,
            taskType: CareTaskType.fertilize,
            action: CareLogAction.completed,
            loggedAt: Value(olderFeed),
            fertilizerId: Value(npkId),
          ),
        );
        await db.into(db.careLogs).insert(
          CareLogsCompanion.insert(
            plantId: plantB,
            taskType: CareTaskType.fertilize,
            action: CareLogAction.completed,
            loggedAt: Value(latestFeed),
            fertilizerId: Value(npkId),
          ),
        );
        // Snoozed fertilize log must NOT count as lastAppliedAt.
        await db.into(db.careLogs).insert(
          CareLogsCompanion.insert(
            plantId: plantB,
            taskType: CareTaskType.fertilize,
            action: CareLogAction.snoozed,
            loggedAt: Value(snoozedFeed),
            fertilizerId: Value(npkId),
          ),
        );

        final summaries = await db.recipesDao.watchFertilizerSummaries().first;
        expect(summaries.length, 2);

        final npkSummary = summaries.firstWhere(
          (s) => s.fertilizer.id == npkId,
        );
        expect(npkSummary.plantCount, 2);
        expect(npkSummary.lastAppliedAt, latestFeed);
        expect(npkSummary.typicalIntervalDays, 14);

        final humusSummary = summaries.firstWhere(
          (s) => s.fertilizer.id == humusId,
        );
        expect(humusSummary.plantCount, 0);
        expect(humusSummary.lastAppliedAt, isNull);
        expect(humusSummary.typicalIntervalDays, isNull);
      },
    );

    test(
      'watchRecentFeedingLogEntries joins plant & optional fertilizer, orders desc, and respects limit',
      () async {
        final spaceId = await db.spacesDao.createSpace(
          SpacesCompanion.insert(
            name: 'Study',
            lightLevel: LightLevel.low,
          ),
        );
        final plantId = await db.plantsDao.createPlant(
          PlantsCompanion.insert(
            spaceId: spaceId,
            nickname: 'ZZ Plant',
            speciesName: 'Zamioculcas zamiifolia',
            potMaterial: PotMaterial.ceramic,
            wateringMethod: WateringMethod.topWater,
          ),
        );
        final fertId = await db.recipesDao.createFertilizer(
          FertilizersCompanion.insert(name: 'Organic Seaweed'),
        );

        // Completed fertilize logs (one with fertilizer, one without).
        await db.into(db.careLogs).insert(
          CareLogsCompanion.insert(
            plantId: plantId,
            taskType: CareTaskType.fertilize,
            action: CareLogAction.completed,
            loggedAt: Value(DateTime(2026, 12, 2)),
            fertilizerId: Value(fertId),
            notes: const Value('Half strength'),
          ),
        );
        await db.into(db.careLogs).insert(
          CareLogsCompanion.insert(
            plantId: plantId,
            taskType: CareTaskType.fertilize,
            action: CareLogAction.completed,
            loggedAt: Value(DateTime(2026, 12, 6)),
            notes: const Value('Ad-hoc compost tea'),
          ),
        );
        // Non-matching logs that must be filtered out.
        await db.into(db.careLogs).insert(
          CareLogsCompanion.insert(
            plantId: plantId,
            taskType: CareTaskType.water,
            action: CareLogAction.completed,
            loggedAt: Value(DateTime(2026, 12, 9)),
          ),
        );
        await db.into(db.careLogs).insert(
          CareLogsCompanion.insert(
            plantId: plantId,
            taskType: CareTaskType.fertilize,
            action: CareLogAction.snoozed,
            loggedAt: Value(DateTime(2026, 12, 10)),
            fertilizerId: Value(fertId),
          ),
        );

        final allEntries = await db.recipesDao
            .watchRecentFeedingLogEntries()
            .first;
        expect(allEntries.length, 2);
        expect(allEntries[0].plantName, 'ZZ Plant');
        expect(allEntries[0].fertilizerName, isNull);
        expect(allEntries[0].log.notes, 'Ad-hoc compost tea');
        expect(allEntries[1].plantName, 'ZZ Plant');
        expect(allEntries[1].fertilizerName, 'Organic Seaweed');
        expect(allEntries[1].log.notes, 'Half strength');

        final limited = await db.recipesDao
            .watchRecentFeedingLogEntries(limit: 1)
            .first;
        expect(limited.length, 1);
        expect(limited.single.log.loggedAt, DateTime(2026, 12, 6));
      },
    );

    test(
      'PropagationsDao.updatePropagationFields updates targeted columns and returns false for missing ID',
      () async {
        final propId = await db.propagationsDao.createPropagation(
          PropagationsCompanion.insert(
            name: 'Pothos Cutting',
            speciesName: const Value('Epipremnum aureum'),
            medium: PropagationMedium.water,
            containerNote: const Value('Glass Tube'),
            stage: const Value(PropagationStage.cutting),
            startedAt: Value(DateTime(2026, 12, 1)),
            waterRefreshIntervalDays: const Value(5),
          ),
        );

        final updated = await db.propagationsDao.updatePropagationFields(
          propId,
          const PropagationsCompanion(
            stage: Value(PropagationStage.rooted),
            notes: Value('Roots ready for potting'),
          ),
        );
        expect(updated, isTrue);

        final row = (await db.propagationsDao.watchAllPropagations().first)
            .single;
        expect(row.name, 'Pothos Cutting');
        expect(row.containerNote, 'Glass Tube');
        expect(row.stage, PropagationStage.rooted);
        expect(row.notes, 'Roots ready for potting');
        expect(row.waterRefreshIntervalDays, 5);

        final missing = await db.propagationsDao.updatePropagationFields(
          9999,
          const PropagationsCompanion(name: Value('Ghost')),
        );
        expect(missing, isFalse);
      },
    );

    test(
      'DemoSeed populates M4 fertilizers, historical feeding log (off today), and 3 starter propagations',
      () async {
        await DemoSeed.seedSampleData(db, now: fixedNow);

        // Completed today stays strictly 2.
        final completedToday = await db.careDao
            .watchCompletedLogsForDay(fixedNow)
            .first;
        expect(completedToday.length, 2);

        // Soil mixes have accurate plant counts (5 on Chunky Aroid, 0 on Succulent).
        final mixes = await db.recipesDao.watchSoilMixesWithIngredients().first;
        final aroid = mixes.firstWhere(
          (m) => m.mix.name == 'Chunky Aroid Mix',
        );
        final desert = mixes.firstWhere(
          (m) => m.mix.name == 'Succulent & Desert Mix',
        );
        expect(aroid.plantCount, 5);
        expect(desert.plantCount, 0);

        // 2 fertilizers + 1 historical feeding log on today - 5 days.
        final fertSummaries = await db.recipesDao
            .watchFertilizerSummaries()
            .first;
        expect(fertSummaries.length, 2);

        final npk = fertSummaries.firstWhere(
          (f) => f.fertilizer.name == 'NPK 12-16-22',
        );
        expect(npk.plantCount, 1);
        expect(npk.typicalIntervalDays, 21);
        expect(npk.lastAppliedAt, fixedToday.subtract(const Duration(days: 5)));

        final humus = fertSummaries.firstWhere(
          (f) => f.fertilizer.name == 'Liquid Humus 15%',
        );
        expect(humus.fertilizer.defaultDilution, '5ml/L');
        expect(humus.fertilizer.notes, 'Organic root & soil booster');
        expect(humus.plantCount, 0);
        expect(humus.lastAppliedAt, isNull);
        expect(humus.typicalIntervalDays, isNull);

        final feedingEntries = await db.recipesDao
            .watchRecentFeedingLogEntries()
            .first;
        expect(feedingEntries.length, 1);
        expect(feedingEntries.single.plantName, 'Monstera Adansonii');
        expect(feedingEntries.single.fertilizerName, 'NPK 12-16-22');
        expect(feedingEntries.single.log.notes, '1.5g/L full feed');
        expect(
          feedingEntries.single.log.loggedAt,
          fixedToday.subtract(const Duration(days: 5)),
        );

        // 3 starter propagations.
        final props = await db.propagationsDao.watchAllPropagations().first;
        expect(props.length, 3);

        final pothosProp = props.firstWhere(
          (p) => p.name == 'Golden Pothos Cutting',
        );
        expect(pothosProp.speciesName, 'Epipremnum aureum');
        expect(pothosProp.medium, PropagationMedium.water);
        expect(pothosProp.containerNote, 'Glass Tube');
        expect(pothosProp.stage, PropagationStage.rooting);
        expect(
          pothosProp.startedAt,
          fixedToday.subtract(const Duration(days: 14)),
        );
        expect(pothosProp.waterRefreshIntervalDays, 5);
        expect(pothosProp.nextWaterRefreshAt, fixedToday);

        final monsteraProp = props.firstWhere((p) => p.name == 'Monstera Node');
        expect(monsteraProp.speciesName, 'Monstera adansonii');
        expect(monsteraProp.medium, PropagationMedium.sphagnumMoss);
        expect(monsteraProp.containerNote, 'Prop Box');
        expect(monsteraProp.stage, PropagationStage.rooting);
        expect(
          monsteraProp.startedAt,
          fixedToday.subtract(const Duration(days: 22)),
        );

        final spiderProp = props.firstWhere(
          (p) => p.name == 'Spider Plant Baby',
        );
        expect(spiderProp.speciesName, 'Chlorophytum comosum');
        expect(spiderProp.medium, PropagationMedium.water);
        expect(spiderProp.containerNote, 'Mini Jar');
        expect(spiderProp.stage, PropagationStage.rooted);
        expect(
          spiderProp.startedAt,
          fixedToday.subtract(const Duration(days: 31)),
        );
      },
    );

    test(
      'M4 Riverpod notifiers and stream providers expose expected state',
      () async {
        await DemoSeed.seedSampleData(db, now: fixedNow);
        final container = ProviderContainer(
          overrides: [appDatabaseProvider.overrideWithValue(db)],
        );
        addTearDown(container.dispose);

        expect(container.read(propagationFilterProvider), PropagationFilter.all);
        container
            .read(propagationFilterProvider.notifier)
            .select(PropagationFilter.rooted);
        expect(
          container.read(propagationFilterProvider),
          PropagationFilter.rooted,
        );

        expect(container.read(recipesTabProvider), RecipesTab.soilMixes);
        container
            .read(recipesTabProvider.notifier)
            .select(RecipesTab.fertilizers);
        expect(container.read(recipesTabProvider), RecipesTab.fertilizers);

        final allProps = await container
            .listen(allPropagationsStreamProvider.future, (_, _) {})
            .read();
        expect(allProps.length, 3);

        final fertSummaries = await container
            .listen(fertilizerSummariesStreamProvider.future, (_, _) {})
            .read();
        expect(fertSummaries.length, 2);

        final feedingLogs = await container
            .listen(recentFeedingLogsStreamProvider.future, (_, _) {})
            .read();
        expect(feedingLogs.length, 1);
      },
    );
  });

  group('AddEditPlantSheet prefill hook', () {
    testWidgets(
      'showAddEditPlantSheet prefills fields for new plant graduation and ignores them when editing',
      (WidgetTester tester) async {
        final db = createMemoryDb();
        try {
          final spaceId = (await tester.runAsync(
            () => db.spacesDao.createSpace(
              SpacesCompanion.insert(
                name: 'Bright Window',
                lightLevel: LightLevel.partialDirect,
              ),
            ),
          ))!;

          int? createdPlantId;
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                appDatabaseProvider.overrideWithValue(db),
                todayClockProvider.overrideWithValue(() => fixedNow),
              ],
              child: MaterialApp(
                home: Scaffold(
                  body: Builder(
                    builder: (context) => ElevatedButton(
                      onPressed: () async {
                        createdPlantId = await showAddEditPlantSheet(
                          context,
                          initialNickname: 'Spider Plant Baby',
                          initialSpeciesName: 'Chlorophytum comosum',
                          initialCoverPhotoPath: 'photos/spider_cutting.jpg',
                          initialNotes: 'Graduated from Mini Jar propagation.',
                        );
                      },
                      child: const Text('Graduate'),
                    ),
                  ),
                ),
              ),
            ),
          );

          await tester.tap(find.text('Graduate'));
          await tester.pumpAndSettle();

          final sheetScrollable = find.descendant(
            of: find.byType(AddEditPlantSheet),
            matching: find.byType(Scrollable),
          ).first;

          await tester.scrollUntilVisible(
            find.byKey(const ValueKey('plant-nickname-field')),
            200,
            scrollable: sheetScrollable,
          );
          final nicknameField = tester.widget<TextFormField>(
            find.byKey(const ValueKey('plant-nickname-field')),
          );
          final speciesField = tester.widget<TextFormField>(
            find.byKey(const ValueKey('plant-species-field')),
          );
          expect(nicknameField.controller?.text, 'Spider Plant Baby');
          expect(speciesField.controller?.text, 'Chlorophytum comosum');

          await tester.scrollUntilVisible(
            find.byKey(const ValueKey('plant-notes-field')),
            300,
            scrollable: sheetScrollable,
          );
          final notesField = tester.widget<TextFormField>(
            find.byKey(const ValueKey('plant-notes-field')),
          );
          expect(
            notesField.controller?.text,
            'Graduated from Mini Jar propagation.',
          );

          await tester.tap(find.byKey(const ValueKey('save-plant-button')));
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 60)),
          );
          await tester.pumpAndSettle();

          expect(createdPlantId, isNotNull);
          final savedPlant = (await tester.runAsync(
            () => db.plantsDao.watchPlantById(createdPlantId!).first,
          ))!;
          expect(savedPlant.spaceId, spaceId);
          expect(savedPlant.nickname, 'Spider Plant Baby');
          expect(savedPlant.speciesName, 'Chlorophytum comosum');
          expect(savedPlant.coverPhotoPath, 'photos/spider_cutting.jpg');
          expect(savedPlant.notes, 'Graduated from Mini Jar propagation.');

          // Editing an existing plant ignores initial* prefill parameters.
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                appDatabaseProvider.overrideWithValue(db),
                todayClockProvider.overrideWithValue(() => fixedNow),
              ],
              child: MaterialApp(
                home: Scaffold(
                  body: AddEditPlantSheet(
                    existingPlant: savedPlant,
                    initialNickname: 'Should Be Ignored',
                    initialSpeciesName: 'Ignored species',
                    initialCoverPhotoPath: 'photos/ignored.jpg',
                    initialNotes: 'Ignored note',
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          final editScrollable = find.descendant(
            of: find.byType(AddEditPlantSheet),
            matching: find.byType(Scrollable),
          ).first;
          await tester.scrollUntilVisible(
            find.byKey(const ValueKey('plant-nickname-field')),
            200,
            scrollable: editScrollable,
          );
          final editNicknameField = tester.widget<TextFormField>(
            find.byKey(const ValueKey('plant-nickname-field')),
          );
          final editSpeciesField = tester.widget<TextFormField>(
            find.byKey(const ValueKey('plant-species-field')),
          );
          expect(editNicknameField.controller?.text, 'Spider Plant Baby');
          expect(editSpeciesField.controller?.text, 'Chlorophytum comosum');

          await tester.scrollUntilVisible(
            find.byKey(const ValueKey('plant-notes-field')),
            300,
            scrollable: editScrollable,
          );
          final editNotesField = tester.widget<TextFormField>(
            find.byKey(const ValueKey('plant-notes-field')),
          );
          expect(
            editNotesField.controller?.text,
            'Graduated from Mini Jar propagation.',
          );
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await tester.runAsync(() => db.close());
        }
      },
    );
  });
}
