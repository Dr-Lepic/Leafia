import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/core/services/soil_mix_validator.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:leafia/data/providers/database_providers.dart';
import 'package:leafia/features/plants/my_plants_screen.dart';
import 'package:leafia/features/plants/widgets/plant_grid_card.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final fixedNow = DateTime(2026, 12, 10, 9, 30);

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

  Widget buildMyPlantsTestApp(AppDatabase db) {
    final router = GoRouter(
      initialLocation: '/plants',
      routes: [
        GoRoute(
          path: '/plants',
          builder: (context, state) => const Scaffold(
            backgroundColor: LeafiaColors.creamCanvas,
            body: MyPlantsScreen(),
          ),
          routes: [
            GoRoute(
              path: ':id',
              builder: (context, state) => Scaffold(
                body: Center(
                  child: Text('Passport ${state.pathParameters['id']}'),
                ),
              ),
            ),
          ],
        ),
      ],
    );

    return ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        todayClockProvider.overrideWithValue(() => fixedNow),
      ],
      child: MaterialApp.router(
        theme: LeafiaTheme.light(),
        routerConfig: router,
      ),
    );
  }

  Future<void> flushDb(WidgetTester tester) async {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 60)),
    );
    await tester.pumpAndSettle();
  }

  Future<void> teardownApp(WidgetTester tester, AppDatabase db) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.runAsync(() => db.close());
  }

  Future<({int verandaId, int livingRoomId, int deskId})> seedCollection(
    AppDatabase db,
  ) async {
    final verandaId = await db.spacesDao.createSpace(
      SpacesCompanion.insert(
        name: 'Shaded Veranda',
        lightLevel: LightLevel.brightIndirect,
        airflowNote: const Value('High Airflow'),
        sortOrder: const Value(0),
      ),
    );
    final livingRoomId = await db.spacesDao.createSpace(
      SpacesCompanion.insert(
        name: 'Living Room',
        lightLevel: LightLevel.mediumIndirect,
        airflowNote: const Value('Calm Indoor'),
        sortOrder: const Value(1),
      ),
    );
    final deskId = await db.spacesDao.createSpace(
      SpacesCompanion.insert(
        name: 'Study Desk',
        lightLevel: LightLevel.low,
        airflowNote: const Value('AC Room'),
        sortOrder: const Value(2),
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
          colorHex: '#2D5A43',
        ),
      ],
    );

    final desertMixId = await db.recipesDao.createSoilMix(
      name: 'Desert Grit Mix',
      ingredients: const [
        SoilMixIngredientInput(
          ingredientName: 'Coarse Sand',
          percentage: 70,
          colorHex: '#E09624',
        ),
        SoilMixIngredientInput(
          ingredientName: 'Pumice',
          percentage: 30,
          colorHex: '#C86D51',
        ),
      ],
    );

    final monsteraId = await db.plantsDao.createPlant(
      PlantsCompanion.insert(
        spaceId: verandaId,
        soilMixId: Value(aroidMixId),
        nickname: 'Monstera Adansonii',
        speciesName: 'Monstera adansonii',
        potMaterial: PotMaterial.terracotta,
        potSizeInches: const Value(6.0),
        wateringMethod: WateringMethod.topWater,
        status: const Value(PlantStatus.thriving),
      ),
    );
    await db.careDao.createSchedule(
      CareSchedulesCompanion.insert(
        plantId: monsteraId,
        taskType: CareTaskType.water,
        intervalDays: 5,
        nextDueAt: DateTime(2026, 12, 12), // +2 days -> Water in 2 days
      ),
    );

    final lilyId = await db.plantsDao.createPlant(
      PlantsCompanion.insert(
        spaceId: verandaId,
        nickname: 'Peace Lily',
        speciesName: 'Spathiphyllum wallisii',
        potMaterial: PotMaterial.ceramic,
        potSizeInches: const Value(8.0),
        wateringMethod: WateringMethod.bottomWater,
        status: const Value(PlantStatus.thirsty),
      ),
    );
    await db.careDao.createSchedule(
      CareSchedulesCompanion.insert(
        plantId: lilyId,
        taskType: CareTaskType.water,
        intervalDays: 4,
        nextDueAt: DateTime(2026, 12, 10), // today -> Water today
      ),
    );

    final zzId = await db.plantsDao.createPlant(
      PlantsCompanion.insert(
        spaceId: deskId,
        soilMixId: Value(desertMixId),
        nickname: 'ZZ Plant',
        speciesName: 'Zamioculcas zamiifolia',
        potMaterial: PotMaterial.ceramic,
        potSizeInches: const Value(6.0),
        wateringMethod: WateringMethod.topWater,
        status: const Value(PlantStatus.quarantined),
      ),
    );
    await db.careDao.createSchedule(
      CareSchedulesCompanion.insert(
        plantId: zzId,
        taskType: CareTaskType.water,
        intervalDays: 14,
        nextDueAt: DateTime(2026, 12, 8), // -2 days -> Overdue
      ),
    );

    return (
      verandaId: verandaId,
      livingRoomId: livingRoomId,
      deskId: deskId,
    );
  }

  group('My Plants Screen Milestone 3 widget tests', () {
    testWidgets(
      'renders 2-column grid with potted count badge, status chips, and water countdowns',
      timeout: const Timeout(Duration(seconds: 15)),
      (WidgetTester tester) async {
        final db = createMemoryDb();
        try {
          await tester.runAsync(() => seedCollection(db));

          await tester.pumpWidget(buildMyPlantsTestApp(db));
          await flushDb(tester);

          expect(find.text('My Plants'), findsOneWidget);
          expect(find.text('3 Potted'), findsOneWidget);

          // 2-column GridView of PlantGridCard widgets
          expect(find.byType(PlantGridCard), findsNWidgets(3));
          final firstCardRect = tester.getRect(find.byType(PlantGridCard).at(0));
          final secondCardRect = tester.getRect(find.byType(PlantGridCard).at(1));
          expect(firstCardRect.top, closeTo(secondCardRect.top, 0.5));
          expect(secondCardRect.left, greaterThan(firstCardRect.right));

          // Status chips
          expect(find.text('Thriving'), findsOneWidget);
          expect(find.text('Thirsty'), findsOneWidget);
          expect(find.text('Quarantined'), findsOneWidget);

          // Water countdowns using todayClockProvider
          expect(find.text('Water in 2 days'), findsOneWidget);
          expect(find.text('Water today'), findsOneWidget);
          expect(find.text('Overdue'), findsOneWidget);

          // Micro labels (soil mix fallback to watering method when mix is null)
          expect(find.text('Terracotta • Chunky Aroid Mix'), findsOneWidget);
          expect(find.text('Ceramic • Bottom Water'), findsOneWidget);
        } finally {
          await teardownApp(tester, db);
        }
      },
    );

    testWidgets(
      'live search filters by nickname, species, space name, and soil mix name',
      timeout: const Timeout(Duration(seconds: 15)),
      (WidgetTester tester) async {
        final db = createMemoryDb();
        try {
          await tester.runAsync(() => seedCollection(db));

          await tester.pumpWidget(buildMyPlantsTestApp(db));
          await flushDb(tester);

          // Open collapsible search bar
          await tester.tap(find.bySemanticsLabel('Search plants'));
          await tester.pumpAndSettle();

          final searchField = find.byKey(
            const ValueKey('my-plants-search-field'),
          );
          expect(searchField, findsOneWidget);

          // 1. Filter by nickname
          await tester.enterText(searchField, 'Monstera');
          await tester.pumpAndSettle();
          expect(find.text('Monstera Adansonii'), findsOneWidget);
          expect(find.text('Peace Lily'), findsNothing);
          expect(find.text('ZZ Plant'), findsNothing);

          // 2. Filter by species name
          await tester.enterText(searchField, 'Spathiphyllum');
          await tester.pumpAndSettle();
          expect(find.text('Peace Lily'), findsOneWidget);
          expect(find.text('Monstera Adansonii'), findsNothing);
          expect(find.text('ZZ Plant'), findsNothing);

          // 3. Filter by space name
          await tester.enterText(searchField, 'Study Desk');
          await tester.pumpAndSettle();
          expect(find.text('ZZ Plant'), findsOneWidget);
          expect(find.text('Monstera Adansonii'), findsNothing);
          expect(find.text('Peace Lily'), findsNothing);

          // 4. Filter by soil mix name
          await tester.enterText(searchField, 'Desert Grit');
          await tester.pumpAndSettle();
          expect(find.text('ZZ Plant'), findsOneWidget);
          expect(find.text('Monstera Adansonii'), findsNothing);
          expect(find.text('Peace Lily'), findsNothing);
        } finally {
          await teardownApp(tester, db);
        }
      },
    );

    testWidgets(
      'space card toggles filtering and clears on second tap',
      timeout: const Timeout(Duration(seconds: 15)),
      (WidgetTester tester) async {
        final db = createMemoryDb();
        try {
          await tester.runAsync(() => seedCollection(db));

          await tester.pumpWidget(buildMyPlantsTestApp(db));
          await flushDb(tester);

          expect(find.byType(PlantGridCard), findsNWidgets(3));

          // Tap Shaded Veranda -> filters down to 2 plants in Shaded Veranda
          await tester.tap(find.text('Shaded Veranda'));
          await tester.pumpAndSettle();
          expect(find.byType(PlantGridCard), findsNWidgets(2));
          expect(find.text('Monstera Adansonii'), findsOneWidget);
          expect(find.text('Peace Lily'), findsOneWidget);
          expect(find.text('ZZ Plant'), findsNothing);

          // Tap Shaded Veranda again -> clears filter back to all 3 plants
          await tester.tap(find.text('Shaded Veranda'));
          await tester.pumpAndSettle();
          expect(find.byType(PlantGridCard), findsNWidgets(3));
          expect(find.text('ZZ Plant'), findsOneWidget);
        } finally {
          await teardownApp(tester, db);
        }
      },
    );

    testWidgets(
      'Spaces Manager creates a new space, edits an existing space, and reorders spaces',
      timeout: const Timeout(Duration(seconds: 15)),
      (WidgetTester tester) async {
        final db = createMemoryDb();
        try {
          await tester.runAsync(() => seedCollection(db));

          await tester.pumpWidget(buildMyPlantsTestApp(db));
          await flushDb(tester);

          // Scroll horizontal microclimate strip to reveal Manage Spaces button
          final manageSpacesFinder = find.text('Manage Spaces');
          await tester.scrollUntilVisible(
            manageSpacesFinder,
            200,
            scrollable: find.byType(Scrollable).at(1),
          );
          await tester.pumpAndSettle();
          await tester.tap(manageSpacesFinder);
          await tester.pumpAndSettle();

          // 1. Create a new space
          await tester.tap(find.text('Add Space'));
          await tester.pumpAndSettle();

          await tester.enterText(
            find.byKey(const ValueKey('space-name-field')),
            'Sunlit Balcony',
          );
          await tester.tap(find.text('Partial Direct'));
          await tester.pumpAndSettle();
          await tester.enterText(
            find.byKey(const ValueKey('space-airflow-field')),
            'Breezy Corner',
          );
          await tester.tap(find.text('Create Space'));
          await flushDb(tester);

          final spacesAfterCreate = (await tester.runAsync(
            () => db.spacesDao.watchAllSpaces().first,
          ))!;
          expect(
            spacesAfterCreate.any(
              (s) =>
                  s.name == 'Sunlit Balcony' &&
                  s.lightLevel == LightLevel.partialDirect &&
                  s.airflowNote == 'Breezy Corner',
            ),
            isTrue,
          );

          // 2. Edit an existing space (Living Room -> Bright Living Room)
          await tester.tap(find.byTooltip('Edit Living Room'));
          await tester.pumpAndSettle();

          await tester.enterText(
            find.byKey(const ValueKey('space-name-field')),
            'Bright Living Room',
          );
          await tester.tap(find.text('Save Space'));
          await flushDb(tester);

          final spacesAfterEdit = (await tester.runAsync(
            () => db.spacesDao.watchAllSpaces().first,
          ))!;
          expect(
            spacesAfterEdit.any((s) => s.name == 'Bright Living Room'),
            isTrue,
          );
          expect(
            spacesAfterEdit.any((s) => s.name == 'Living Room'),
            isFalse,
          );

          // 3. Reorder spaces via ReorderableListView callback (move index 0 to index 2)
          final reorderableList = tester.widget<ReorderableListView>(
            find.byType(ReorderableListView),
          );
          expect(reorderableList.onReorderItem, isNotNull);
          final firstSpaceBefore = spacesAfterEdit.first;
          reorderableList.onReorderItem!(0, 2);
          await flushDb(tester);

          final spacesAfterReorder = (await tester.runAsync(
            () => db.spacesDao.watchAllSpaces().first,
          ))!;
          expect(spacesAfterReorder[2].id, firstSpaceBefore.id);
          expect(spacesAfterReorder[2].sortOrder, 2);
          expect(spacesAfterReorder[0].sortOrder, 0);

          // 4. Attempting to delete non-empty space shows helpful snackbar
          await tester.tap(find.byTooltip('Delete Shaded Veranda'));
          await flushDb(tester);
          expect(
            find.textContaining('Cannot delete "Shaded Veranda"'),
            findsAtLeastNWidgets(1),
          );
        } finally {
          await teardownApp(tester, db);
        }
      },
    );

    testWidgets(
      'Add Plant sheet picks a plant from StarterPlantsLibrary with autofill and saves plant + watering schedule',
      timeout: const Timeout(Duration(seconds: 15)),
      (WidgetTester tester) async {
        final db = createMemoryDb();
        try {
          await tester.runAsync(() => seedCollection(db));

          await tester.pumpWidget(buildMyPlantsTestApp(db));
          await flushDb(tester);

          // Open Add Plant modal sheet
          await tester.tap(find.text('Add Plant'));
          await tester.pumpAndSettle();

          // Search StarterPlantsLibrary for Snake Plant
          final starterSearch = find.byKey(
            const ValueKey('starter-library-search'),
          );
          expect(starterSearch, findsOneWidget);
          await tester.enterText(starterSearch, 'Snake Plant');
          await tester.pumpAndSettle();

          // Tap the Snake Plant template card to autofill fields
          await tester.tap(find.text('Dracaena trifasciata'));
          await tester.pumpAndSettle();

          // Scroll through the sheet to verify autofill values on form fields
          final sheetScrollable = find
              .descendant(
                of: find.byType(Form),
                matching: find.byType(Scrollable),
              )
              .first;

          final nicknameFinder = find.byKey(
            const ValueKey('plant-nickname-field'),
          );
          await tester.scrollUntilVisible(
            nicknameFinder,
            200,
            scrollable: sheetScrollable,
          );
          await tester.pumpAndSettle();

          final speciesFinder = find.byKey(
            const ValueKey('plant-species-field'),
          );
          await tester.scrollUntilVisible(
            speciesFinder,
            200,
            scrollable: sheetScrollable,
          );
          await tester.pumpAndSettle();

          final nicknameField = tester.widget<TextFormField>(nicknameFinder);
          final speciesField = tester.widget<TextFormField>(speciesFinder);
          expect(nicknameField.controller?.text, 'Snake Plant');
          expect(speciesField.controller?.text, 'Dracaena trifasciata');

          final potSizeFinder = find.byKey(const ValueKey('pot-size-field'));
          await tester.scrollUntilVisible(
            potSizeFinder,
            250,
            scrollable: sheetScrollable,
          );
          await tester.pumpAndSettle();
          final potSizeField = tester.widget<TextFormField>(potSizeFinder);
          expect(potSizeField.controller?.text, '6');

          final intervalLabel = find.byKey(
            const ValueKey('watering-interval-label'),
          );
          await tester.scrollUntilVisible(
            intervalLabel,
            250,
            scrollable: sheetScrollable,
          );
          await tester.pumpAndSettle();
          expect(find.text('Water every 14 days'), findsOneWidget);

          // Save Plant
          await tester.tap(find.byKey(const ValueKey('save-plant-button')));
          await flushDb(tester);

          // Verify plant + watering schedule persisted in SQLite
          final savedPlants = (await tester.runAsync(
            () => db.plantsDao.watchAllPlants().first,
          ))!;
          final snakePlant = savedPlants.firstWhere(
            (p) => p.nickname == 'Snake Plant',
          );
          expect(snakePlant.speciesName, 'Dracaena trifasciata');
          expect(snakePlant.potMaterial, PotMaterial.terracotta);
          expect(snakePlant.potSizeInches, 6.0);
          expect(snakePlant.wateringMethod, WateringMethod.topWater);
          expect(snakePlant.petSafe, isFalse);
          expect(snakePlant.mistingSensitive, isTrue);

          final schedules = (await tester.runAsync(
            () => (db.select(db.careSchedules)
                  ..where((t) => t.plantId.equals(snakePlant.id)))
                .get(),
          ))!;
          expect(schedules, hasLength(1));
          expect(schedules.first.taskType, CareTaskType.water);
          expect(schedules.first.intervalDays, 14);
          expect(schedules.first.adaptiveEnabled, isTrue);
          expect(schedules.first.nextDueAt, DateTime(2026, 12, 24));

          // Grid now shows 4 Potted including Snake Plant
          expect(find.text('4 Potted'), findsOneWidget);
          expect(find.text('Snake Plant'), findsOneWidget);
        } finally {
          await teardownApp(tester, db);
        }
      },
    );

    testWidgets(
      'empty state loads sample garden and tapping a plant card opens Plant Passport route',
      timeout: const Timeout(Duration(seconds: 15)),
      (WidgetTester tester) async {
        final db = createMemoryDb();
        try {
          await tester.pumpWidget(buildMyPlantsTestApp(db));
          await flushDb(tester);

          expect(find.text('0 Potted'), findsOneWidget);
          expect(find.text('Load Sample Garden'), findsOneWidget);

          await tester.tap(find.text('Load Sample Garden'));
          await flushDb(tester);

          expect(find.text('5 Potted'), findsOneWidget);
          expect(find.text('Monstera Adansonii'), findsOneWidget);

          await tester.tap(find.text('Monstera Adansonii'));
          await tester.pumpAndSettle();

          expect(find.textContaining('Passport '), findsOneWidget);
        } finally {
          await teardownApp(tester, db);
        }
      },
    );
  });
}
