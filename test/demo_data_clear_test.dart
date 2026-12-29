import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leafia/core/services/soil_mix_validator.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:leafia/data/providers/database_providers.dart';
import 'package:leafia/data/seed/demo_seed.dart';
import 'package:leafia/main.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

AppDatabase _createMemoryDb() {
  return AppDatabase(
    DatabaseConnection(
      NativeDatabase.memory(),
      closeStreamsSynchronously: true,
    ),
  );
}

Future<void> _flushDb(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 50)),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 120));
}

Future<void> _teardownApp(WidgetTester tester, AppDatabase db) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
  await tester.runAsync(() => db.close());
}

void main() {
  final fixedMorning = DateTime(2026, 4, 15, 9, 0);

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('DemoSeed selective clearing', () {
    test('clears all seeded demo records when no user data exists', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      final seeded = await DemoSeed.seedSampleData(db, now: fixedMorning);
      expect(seeded, isTrue);

      final before = await DemoSeed.inspectActiveDemoData(db);
      expect(before.hasDemoData, isTrue);
      expect(before.demoPlantCount, 5);
      expect(before.demoPropagationCount, 3);
      expect(before.demoSpaceCount, 4);
      expect(before.demoSoilMixCount, 2);
      expect(before.demoFertilizerCount, 2);
      expect(before.userPlantCount, 0);

      final result = await DemoSeed.clearDemoData(db);
      expect(result.removedPlants, 5);
      expect(result.removedPropagations, 3);
      expect(result.removedSpaces, 4);
      expect(result.removedSoilMixes, 2);
      expect(result.removedFertilizers, 2);
      expect(result.preservedUserPlants, 0);

      expect(await db.select(db.plants).get(), isEmpty);
      expect(await db.select(db.spaces).get(), isEmpty);
      expect(await db.select(db.propagations).get(), isEmpty);
      expect(await db.select(db.soilMixes).get(), isEmpty);
      expect(await db.select(db.fertilizers).get(), isEmpty);
      expect(await db.select(db.careSchedules).get(), isEmpty);
      expect(await db.select(db.careLogs).get(), isEmpty);

      final after = await DemoSeed.inspectActiveDemoData(db);
      expect(after.hasDemoData, isFalse);
    });

    test(
      'clears ONLY demo data while preserving user plants, cuttings, custom recipes, and adopted demo spaces/recipes',
      () async {
        final db = AppDatabase(NativeDatabase.memory());
        addTearDown(db.close);

        await DemoSeed.seedSampleData(db, now: fixedMorning);
        final spaces = await db.select(db.spaces).get();
        final mixes = await db.select(db.soilMixes).get();
        final fertilizers = await db.select(db.fertilizers).get();
        final demoPlants = await db.select(db.plants).get();

        final livingRoom = spaces.firstWhere((s) => s.name == 'Living Room');
        final aroidMix = mixes.firstWhere((m) => m.name == 'Chunky Aroid Mix');
        final npk = fertilizers.firstWhere((f) => f.name == 'NPK 12-16-22');
        final demoPothos = demoPlants.firstWhere(
          (p) => p.nickname == 'Golden Pothos',
        );

        // User creates a plant inside a demo space using a demo soil mix & fertilizer.
        final userPlantInDemoSpaceId = await db.plantsDao.createPlant(
          PlantsCompanion.insert(
            spaceId: livingRoom.id,
            soilMixId: Value(aroidMix.id),
            nickname: 'My Fiddle Leaf',
            speciesName: 'Ficus lyrata',
            potMaterial: PotMaterial.ceramic,
            wateringMethod: WateringMethod.topWater,
          ),
        );
        await db.careDao.createSchedule(
          CareSchedulesCompanion.insert(
            plantId: userPlantInDemoSpaceId,
            taskType: CareTaskType.fertilize,
            intervalDays: 14,
            fertilizerId: Value(npk.id),
            nextDueAt: fixedMorning,
          ),
        );

        // User creates their own space, soil mix, fertilizer, plant, cutting, and wishlist item.
        final userSpaceId = await db.spacesDao.createSpace(
          SpacesCompanion.insert(
            name: 'Balcony Shelf',
            lightLevel: LightLevel.brightIndirect,
          ),
        );
        final userMixId = await db.recipesDao.createSoilMix(
          name: 'My Orchid Bark',
          ingredients: const [
            SoilMixIngredientInput(
              ingredientName: 'Pine Bark',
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
        await db.recipesDao.createFertilizer(
          FertilizersCompanion.insert(name: 'Fish Emulsion'),
        );
        await db.plantsDao.createPlant(
          PlantsCompanion.insert(
            spaceId: userSpaceId,
            soilMixId: Value(userMixId),
            nickname: 'My ZZ Plant',
            speciesName: 'Zamioculcas zamiifolia',
            potMaterial: PotMaterial.terracotta,
            wateringMethod: WateringMethod.bottomWater,
          ),
        );
        // User propagation referencing a demo parent plant should survive with parentPlantId = null.
        final userCuttingId = await db.propagationsDao.createPropagation(
          PropagationsCompanion.insert(
            parentPlantId: Value(demoPothos.id),
            name: 'My Pothos Clip',
            medium: PropagationMedium.water,
          ),
        );
        await db.wishlistDao.createWishlistItem(
          WishlistItemsCompanion.insert(
            speciesKey: const Value('thai_constellation'),
            commonName: 'Thai Constellation',
            speciesName: 'Monstera deliciosa',
          ),
        );

        final statusBefore = await DemoSeed.inspectActiveDemoData(db);
        expect(statusBefore.hasDemoData, isTrue);
        expect(statusBefore.demoPlantCount, 5);
        expect(statusBefore.userPlantCount, 2);

        final result = await DemoSeed.clearDemoData(db);
        expect(result.removedPlants, 5);
        expect(result.removedPropagations, 3);
        expect(result.removedSpaces, 3); // Living Room kept for My Fiddle Leaf
        expect(result.removedSoilMixes, 1); // Chunky Aroid Mix kept
        expect(result.removedFertilizers, 1); // NPK 12-16-22 kept
        expect(result.preservedUserPlants, 2);
        expect(result.preservedSharedSpaces, 1);

        final remainingPlants = await db.select(db.plants).get();
        expect(
          remainingPlants.map((p) => p.nickname).toSet(),
          {'My Fiddle Leaf', 'My ZZ Plant'},
        );

        final remainingSpaces = await db.select(db.spaces).get();
        expect(
          remainingSpaces.map((s) => s.name).toSet(),
          {'Living Room', 'Balcony Shelf'},
        );

        final remainingMixes = await db.select(db.soilMixes).get();
        expect(
          remainingMixes.map((m) => m.name).toSet(),
          {'Chunky Aroid Mix', 'My Orchid Bark'},
        );

        final remainingFerts = await db.select(db.fertilizers).get();
        expect(
          remainingFerts.map((f) => f.name).toSet(),
          {'NPK 12-16-22', 'Fish Emulsion'},
        );

        final remainingProps = await db.select(db.propagations).get();
        expect(remainingProps.length, 1);
        expect(remainingProps.first.id, userCuttingId);
        expect(remainingProps.first.name, 'My Pothos Clip');
        expect(remainingProps.first.parentPlantId, isNull);

        final remainingWishlist = await db.select(db.wishlistItems).get();
        expect(remainingWishlist.length, 1);
        expect(remainingWishlist.first.commonName, 'Thai Constellation');

        final statusAfter = await DemoSeed.inspectActiveDemoData(db);
        expect(statusAfter.hasDemoData, isFalse);
      },
    );
  });

  group('Demo Data Today banner & Settings clear flow', () {
    testWidgets(
      'Today shows demo notice banner linking to Settings, and clearing at bottom of Settings keeps user plant',
      (tester) async {
        final db = _createMemoryDb();
        try {
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                appDatabaseProvider.overrideWithValue(db),
                todayClockProvider.overrideWithValue(() => fixedMorning),
              ],
              child: const LeafiaApp(),
            ),
          );
          await _flushDb(tester);

          // Empty garden: no demo banner.
          expect(
            find.byKey(const ValueKey('today-demo-data-banner')),
            findsNothing,
          );

          // Load sample garden -> demo banner appears on Today.
          await tester.tap(find.text('Load Sample Garden'));
          await _flushDb(tester);

          expect(
            find.byKey(const ValueKey('today-demo-data-banner')),
            findsOneWidget,
          );
          expect(find.text('Sample demo data active'), findsOneWidget);

          // User adds a personal plant while exploring demo data.
          await tester.runAsync(() async {
            final spaces = await db.select(db.spaces).get();
            await db.plantsDao.createPlant(
              PlantsCompanion.insert(
                spaceId: spaces.first.id,
                nickname: 'My Monstera Thai',
                speciesName: 'Monstera deliciosa',
                potMaterial: PotMaterial.ceramic,
                wateringMethod: WateringMethod.topWater,
              ),
            );
          });
          await _flushDb(tester);

          // Tap Settings shortcut inside the demo banner.
          await tester.tap(
            find.byKey(const ValueKey('today-demo-banner-settings-button')),
          );
          await _flushDb(tester);
          await tester.pump(const Duration(milliseconds: 350));

          // Scroll to the very bottom of Settings to reveal Sample Demo Data card.
          final scrollable = find.byType(Scrollable).first;
          await tester.scrollUntilVisible(
            find.byKey(const ValueKey('settings-clear-demo-button')),
            300,
            scrollable: scrollable,
          );
          await tester.pump(const Duration(milliseconds: 200));

          expect(
            find.byKey(const ValueKey('settings-demo-data-section')),
            findsOneWidget,
          );
          expect(
            find.textContaining('Your 1 plant and everything you created'),
            findsOneWidget,
          );

          // Tap Clear Demo Data -> confirm dialog -> confirm.
          await tester.tap(
            find.byKey(const ValueKey('settings-clear-demo-button')),
          );
          await tester.pump(const Duration(milliseconds: 300));
          expect(
            find.byKey(const ValueKey('clear-demo-confirm-dialog')),
            findsOneWidget,
          );

          await tester.tap(
            find.byKey(const ValueKey('clear-demo-confirm-button')),
          );
          await _flushDb(tester);
          await tester.pump(const Duration(milliseconds: 350));

          // Demo section disappears from Settings, and SnackBar confirms user plant kept.
          expect(
            find.byKey(const ValueKey('settings-demo-data-section')),
            findsNothing,
          );
          expect(
            find.textContaining('Your 1 plant and records were kept'),
            findsOneWidget,
          );

          // Navigate back to Today -> demo banner is gone and user plant remains in DB.
          await tester.scrollUntilVisible(
            find.byKey(const ValueKey('settings-back-button')),
            -400,
            scrollable: scrollable,
          );
          await tester.tap(find.byKey(const ValueKey('settings-back-button')));
          await _flushDb(tester);
          await tester.pump(const Duration(milliseconds: 350));

          expect(
            find.byKey(const ValueKey('today-demo-data-banner')),
            findsNothing,
          );
          final remainingPlants = await tester.runAsync(
            () => db.select(db.plants).get(),
          );
          expect(remainingPlants?.length, 1);
          expect(remainingPlants?.first.nickname, 'My Monstera Thai');
        } finally {
          await _teardownApp(tester, db);
        }
      },
    );
  });
}
