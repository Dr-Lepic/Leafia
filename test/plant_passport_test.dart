import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leafia/app/router.dart';
import 'package:leafia/core/services/photo_storage_service.dart';
import 'package:leafia/core/services/soil_mix_validator.dart';
import 'package:leafia/core/widgets/plant_mood_avatar.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:leafia/data/providers/database_providers.dart';
import 'package:leafia/main.dart';
import 'package:material_ui/material_ui.dart';

class _SeededPassportFixture {
  const _SeededPassportFixture({
    required this.plantId,
    required this.waterScheduleId,
  });

  final int plantId;
  final int waterScheduleId;
}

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

  Future<_SeededPassportFixture> seedPassportPlant(
    AppDatabase db, {
    required DateTime nextWaterDue,
    bool includeGrowthPhotos = true,
  }) async {
    final spaceId = await db.spacesDao.createSpace(
      SpacesCompanion.insert(
        name: 'Shaded Veranda',
        lightLevel: LightLevel.brightIndirect,
        airflowNote: const Value('High Airflow'),
      ),
    );

    final mixId = await db.recipesDao.createSoilMix(
      name: 'Chunky Aroid Mix',
      notes: 'Airy blend for tropical foliage.',
      ingredients: const [
        SoilMixIngredientInput(
          ingredientName: 'Coco Peat',
          percentage: 60,
          colorHex: '#C86D51',
        ),
        SoilMixIngredientInput(
          ingredientName: 'Perlite',
          percentage: 40,
          colorHex: '#E09624',
        ),
      ],
    );

    final plantId = await db.plantsDao.createPlant(
      PlantsCompanion.insert(
        spaceId: spaceId,
        soilMixId: Value(mixId),
        nickname: 'Monstera Adansonii',
        speciesName: 'Swiss Cheese Vine',
        potMaterial: PotMaterial.terracotta,
        potSizeInches: const Value(6.0),
        hasDrainage: const Value(true),
        wateringMethod: WateringMethod.topWater,
        petSafe: const Value(false),
        status: const Value(PlantStatus.thriving),
      ),
    );

    final waterScheduleId = await db.careDao.createSchedule(
      CareSchedulesCompanion.insert(
        plantId: plantId,
        taskType: CareTaskType.water,
        intervalDays: 5,
        adaptiveEnabled: const Value(true),
        nextDueAt: nextWaterDue,
      ),
    );

    if (includeGrowthPhotos) {
      await db.plantsDao.addGrowthPhoto(
        GrowthPhotosCompanion.insert(
          plantId: plantId,
          filePath: '/nonexistent/oct_growth.jpg',
          takenAt: Value(DateTime(2026, 10, 12)),
          note: const Value('First fenestrated leaf'),
        ),
      );
      await db.plantsDao.addGrowthPhoto(
        GrowthPhotosCompanion.insert(
          plantId: plantId,
          filePath: '/nonexistent/dec_growth.jpg',
          takenAt: Value(DateTime(2026, 12, 10)),
          note: const Value('Climbing new moss pole'),
        ),
      );
    }

    return _SeededPassportFixture(
      plantId: plantId,
      waterScheduleId: waterScheduleId,
    );
  }

  Future<void> pumpPassportRoute(
    WidgetTester tester, {
    required AppDatabase db,
    required int plantId,
    PhotoStorageService? photoStorage,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          todayClockProvider.overrideWithValue(() => fixedNow),
          if (photoStorage != null)
            photoStorageServiceProvider.overrideWithValue(photoStorage),
        ],
        child: const LeafiaApp(),
      ),
    );
    await flushDb(tester);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(LeafiaApp)),
    );
    container.read(routerProvider).go('/plants/$plantId');
    await flushDb(tester);
  }

  group('Plant Passport Milestone 3 widget tests', () {
    testWidgets(
      'renders hero, identity, pet-safety chip, 3-column Potted Specs strip, Care Cycles, Growth Journal, and sticky Hold to Water bar',
      timeout: const Timeout(Duration(seconds: 15)),
      (WidgetTester tester) async {
        final db = createMemoryDb();
        try {
          final fixture = (await tester.runAsync(
            () => seedPassportPlant(db, nextWaterDue: DateTime(2026, 12, 13)),
          ))!;

          await pumpPassportRoute(tester, db: db, plantId: fixture.plantId);

          // Hero header
          final hero = tester.widget<Hero>(find.byType(Hero));
          expect(hero.tag, 'plant-photo-${fixture.plantId}');

          // Floating mood card
          expect(find.byType(PlantMoodAvatar), findsOneWidget);
          expect(find.text('Thriving • Next water in 3 days'), findsOneWidget);

          // Identity + chips
          expect(find.text('Monstera Adansonii'), findsOneWidget);
          expect(find.text('Swiss Cheese Vine'), findsOneWidget);
          expect(
            find.text('Shaded Veranda • Bright Indirect'),
            findsOneWidget,
          );
          expect(find.text('Toxic to Pets'), findsOneWidget);

          // 3-column Potted Specs strip
          expect(find.text('Pot'), findsOneWidget);
          expect(find.text('Terracotta 6 in (Drainage)'), findsOneWidget);
          expect(find.text('Mix'), findsOneWidget);
          expect(find.text('Chunky Aroid Mix'), findsOneWidget);
          expect(find.text('Watering'), findsWidgets);
          expect(find.text('Top Water • ~5d (Adaptive)'), findsOneWidget);

          // Sticky primary action bar
          expect(find.text('Hold to Water'), findsOneWidget);

          // Care Cycles section
          await tester.scrollUntilVisible(
            find.text('Care Cycles'),
            200,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          expect(find.text('Care Cycles'), findsOneWidget);
          expect(find.text('Watering'), findsNWidgets(2));
          expect(find.text('Every 5d • Adaptive • In 3 days'), findsOneWidget);

          // Growth Journal section
          await tester.scrollUntilVisible(
            find.text('Add Ghost-Overlay Photo'),
            250,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          expect(find.text('Growth Journal'), findsOneWidget);
          expect(find.text('Oct 12'), findsOneWidget);
          expect(find.text('Dec 10'), findsOneWidget);
          expect(find.text('Add Ghost-Overlay Photo'), findsOneWidget);
        } finally {
          await teardownApp(tester, db);
        }
      },
    );

    testWidgets(
      'tapping Mix spec card navigates to /recipes',
      timeout: const Timeout(Duration(seconds: 15)),
      (WidgetTester tester) async {
        final db = createMemoryDb();
        try {
          final fixture = (await tester.runAsync(
            () => seedPassportPlant(db, nextWaterDue: DateTime(2026, 12, 13)),
          ))!;

          await pumpPassportRoute(tester, db: db, plantId: fixture.plantId);

          final mixCard = find.text('Chunky Aroid Mix');
          await tester.ensureVisible(mixCard);
          await tester.pumpAndSettle();
          await tester.tap(mixCard);
          await flushDb(tester);

          final container = ProviderScope.containerOf(
            tester.element(find.byType(LeafiaApp)),
          );
          expect(
            container.read(routerProvider).routerDelegate.currentConfiguration.uri.path,
            '/recipes',
          );
          expect(find.text('Mixes & Nutrition'), findsOneWidget);
        } finally {
          await teardownApp(tester, db);
        }
      },
    );

    testWidgets(
      'adds care cycle via editor sheet, toggles Quarantine status, and inline Still Damp delays watering by 2 days',
      timeout: const Timeout(Duration(seconds: 15)),
      (WidgetTester tester) async {
        final db = createMemoryDb();
        try {
          final fixture = (await tester.runAsync(
            () => seedPassportPlant(db, nextWaterDue: DateTime(2026, 12, 10)),
          ))!;

          await pumpPassportRoute(tester, db: db, plantId: fixture.plantId);

          // Scroll to Care Cycles
          await tester.scrollUntilVisible(
            find.text('+ Add Cycle'),
            220,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();

          // 1. Add a Wipe Leaves care cycle via CareCycleEditorSheet
          await tester.tap(find.text('+ Add Cycle'));
          await tester.pumpAndSettle();
          expect(find.text('Add Care Cycle'), findsOneWidget);

          await tester.tap(find.text('Wipe Leaves'));
          await tester.pumpAndSettle();

          final saveBtn = find.text('Save Care Cycle');
          await tester.ensureVisible(saveBtn);
          await tester.pumpAndSettle();
          await tester.tap(saveBtn);
          await flushDb(tester);

          expect(find.text('Leaf Wipe'), findsOneWidget);
          final schedules = (await tester.runAsync(
            () => (db.select(db.careSchedules)
                  ..where((t) => t.plantId.equals(fixture.plantId)))
                .get(),
          ))!;
          expect(schedules.length, 2);
          expect(
            schedules.any((s) => s.taskType == CareTaskType.wipeLeaves),
            isTrue,
          );

          // 2. Toggle Quarantine -> updates PlantStatus.quarantined
          final quarantineChip = find.text('Quarantine');
          await tester.ensureVisible(quarantineChip);
          await tester.pumpAndSettle();
          await tester.tap(quarantineChip);
          await flushDb(tester);

          expect(find.text('Quarantined'), findsOneWidget);
          final updatedPlant = (await tester.runAsync(
            () => (db.select(db.plants)
                  ..where((t) => t.id.equals(fixture.plantId)))
                .getSingle(),
          ))!;
          expect(updatedPlant.status, PlantStatus.quarantined);

          // 3. Inline Still Damp delays watering by 2 days (2026-12-10 -> 2026-12-12)
          final stillDampBtn = find.text('Still Damp');
          await tester.ensureVisible(stillDampBtn);
          await tester.pumpAndSettle();
          await tester.tap(stillDampBtn);
          await flushDb(tester);

          expect(find.textContaining('snoozed for 2 days'), findsOneWidget);
          final updatedWater = (await tester.runAsync(
            () => (db.select(db.careSchedules)
                  ..where((t) => t.id.equals(fixture.waterScheduleId)))
                .getSingle(),
          ))!;
          expect(updatedWater.nextDueAt, DateTime(2026, 12, 12));
          expect(updatedWater.snoozeCountCurrentCycle, 1);
        } finally {
          await teardownApp(tester, db);
        }
      },
    );

    testWidgets(
      'opening GhostOverlayCameraScreen renders 0%-70% opacity slider defaulting to 35% without crashing when camera is unavailable',
      timeout: const Timeout(Duration(seconds: 15)),
      (WidgetTester tester) async {
        final db = createMemoryDb();
        final tempDir = Directory.systemTemp.createTempSync('leafia_ghost_');
        final photoStorage = PhotoStorageService(
          documentsDirectoryProvider: () async => tempDir,
          enableCompression: false,
        );
        try {
          final fixture = (await tester.runAsync(
            () => seedPassportPlant(db, nextWaterDue: DateTime(2026, 12, 13)),
          ))!;

          await pumpPassportRoute(
            tester,
            db: db,
            plantId: fixture.plantId,
            photoStorage: photoStorage,
          );

          await tester.scrollUntilVisible(
            find.text('Add Ghost-Overlay Photo'),
            250,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();

          await tester.tap(find.text('Add Ghost-Overlay Photo'));
          await flushDb(tester);

          expect(find.text('Ghost-Overlay Camera'), findsOneWidget);
          expect(find.text('Camera preview unavailable'), findsOneWidget);
          expect(find.text('Pick from Gallery'), findsOneWidget);
          expect(find.text('Capture Placeholder'), findsOneWidget);
          expect(find.text('0%'), findsOneWidget);
          expect(find.text('70%'), findsOneWidget);
          expect(find.text('35%'), findsWidgets);

          final sliderFinder = find.byKey(const Key('ghost-opacity-slider'));
          expect(sliderFinder, findsOneWidget);
          final slider = tester.widget<Slider>(sliderFinder);
          expect(slider.min, 0.0);
          expect(slider.max, closeTo(0.70, 0.001));
          expect(slider.value, closeTo(0.35, 0.001));

          // Capture placeholder saves to PhotoStorageService and inserts into growth_photos
          await tester.tap(find.text('Capture Placeholder'));
          for (var i = 0; i < 10; i++) {
            await flushDb(tester);
            if (find.text('Ghost-Overlay Camera').evaluate().isEmpty) break;
          }

          expect(find.text('Ghost-Overlay Camera'), findsNothing);
          final photos = (await tester.runAsync(
            () => (db.select(db.growthPhotos)
                  ..where((t) => t.plantId.equals(fixture.plantId)))
                .get(),
          ))!;
          expect(photos.length, 3);
        } finally {
          await teardownApp(tester, db);
          if (tempDir.existsSync()) {
            tempDir.deleteSync(recursive: true);
          }
        }
      },
    );

    testWidgets(
      'opening GrowthTimelineSliderSheet with 2 growth photos renders before/after comparison scrubber',
      timeout: const Timeout(Duration(seconds: 15)),
      (WidgetTester tester) async {
        final db = createMemoryDb();
        try {
          final fixture = (await tester.runAsync(
            () => seedPassportPlant(db, nextWaterDue: DateTime(2026, 12, 13)),
          ))!;

          await pumpPassportRoute(tester, db: db, plantId: fixture.plantId);

          await tester.scrollUntilVisible(
            find.text('Compare'),
            250,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();

          await tester.tap(find.text('Compare'));
          await tester.pumpAndSettle();

          expect(find.text('Growth Timeline'), findsOneWidget);
          expect(find.text('Before • Oct 12'), findsWidgets);
          expect(find.text('After • Dec 10'), findsWidgets);
          expect(find.text('50%'), findsOneWidget);

          final sliderFinder = find.byKey(const Key('growth-timeline-slider'));
          expect(sliderFinder, findsOneWidget);
          final slider = tester.widget<Slider>(sliderFinder);
          expect(slider.min, 0.0);
          expect(slider.max, 1.0);
          expect(slider.value, closeTo(0.5, 0.001));

          // Scrub slider toward right edge
          await tester.drag(sliderFinder, const Offset(120, 0));
          await tester.pumpAndSettle();
          final updatedSlider = tester.widget<Slider>(sliderFinder);
          expect(updatedSlider.value, greaterThan(0.5));
        } finally {
          await teardownApp(tester, db);
        }
      },
    );
  });
}
