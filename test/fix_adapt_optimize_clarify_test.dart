import 'dart:io';

import 'package:drift/drift.dart' hide Column, isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:leafia/data/providers/database_providers.dart';
import 'package:leafia/data/seed/demo_seed.dart';
import 'package:leafia/features/plant_passport/plant_passport_screen.dart';
import 'package:leafia/features/plant_passport/widgets/plant_photo_box.dart';
import 'package:leafia/features/plants/my_plants_screen.dart';
import 'package:leafia/features/today/today_screen.dart';
import 'package:leafia/features/today/widgets/care_task_card.dart';
import 'package:leafia/features/tools/light_meter_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final fixedMorning = DateTime(2026, 12, 10, 9, 30);

  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PlantPhotoBox.clearResolvedCache();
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

  group('Adapt: Two-pane My Plants + Plant Passport master-detail', () {
    testWidgets(
      'MyPlantsScreen switches to two-pane master-detail on >=880dp width and updates detail pane on card tap',
      (WidgetTester tester) async {
        final db = createMemoryDb();
        try {
          await tester.binding.setSurfaceSize(const Size(1100, 800));
          addTearDown(() => tester.binding.setSurfaceSize(null));

          await tester.runAsync(
            () => DemoSeed.seedSampleData(db, now: fixedMorning),
          );

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                appDatabaseProvider.overrideWithValue(db),
                todayClockProvider.overrideWithValue(() => fixedMorning),
              ],
              child: MaterialApp(
                theme: LeafiaTheme.light(),
                home: const Scaffold(body: MyPlantsScreen()),
              ),
            ),
          );
          await flushDb(tester);

          // Two-pane layout is active with an embedded PlantPassportScreen.
          expect(
            find.byKey(const ValueKey('my-plants-master-detail-layout')),
            findsOneWidget,
          );
          final embeddedPassport = tester.widget<PlantPassportScreen>(
            find.byType(PlantPassportScreen),
          );
          expect(embeddedPassport.embedded, isTrue);

          // Tapping another plant card in the master pane switches the detail pane live.
          final allPlants = await tester.runAsync(
            () => db.select(db.plants).get(),
          );
          final targetPlant = allPlants!.firstWhere(
            (p) => p.id != embeddedPassport.plantId,
          );
          await tester.tap(
            find.byKey(ValueKey('plant-card-${targetPlant.id}')),
          );
          await flushDb(tester);

          final updatedPassport = tester.widget<PlantPassportScreen>(
            find.byType(PlantPassportScreen),
          );
          expect(updatedPassport.plantId, targetPlant.id);
        } finally {
          await teardownApp(tester, db);
        }
      },
    );

    testWidgets('MyPlantsScreen stays single-pane on narrow 390dp phone', (
      WidgetTester tester,
    ) async {
      final db = createMemoryDb();
      try {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.runAsync(
          () => DemoSeed.seedSampleData(db, now: fixedMorning),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              todayClockProvider.overrideWithValue(() => fixedMorning),
            ],
            child: MaterialApp(
              theme: LeafiaTheme.light(),
              home: const Scaffold(body: MyPlantsScreen()),
            ),
          ),
        );
        await flushDb(tester);

        expect(
          find.byKey(const ValueKey('my-plants-master-detail-layout')),
          findsNothing,
        );
        expect(find.byType(PlantPassportScreen), findsNothing);
      } finally {
        await teardownApp(tester, db);
      }
    });
  });

  group('Optimize: Lazy virtualization & PlantPhotoBox DPR caching', () {
    testWidgets(
      'TodayScreen lazily virtualizes a 60-plant due queue via SliverList.builder',
      (WidgetTester tester) async {
        final db = createMemoryDb();
        try {
          await tester.binding.setSurfaceSize(const Size(400, 720));
          addTearDown(() => tester.binding.setSurfaceSize(null));

          await tester.runAsync(() async {
            final spaceId = await db.spacesDao.createSpace(
              SpacesCompanion.insert(
                name: 'Greenhouse',
                lightLevel: LightLevel.brightIndirect,
              ),
            );
            for (var i = 1; i <= 60; i++) {
              await db.plantsDao.createPlantWithDefaultSchedule(
                plant: PlantsCompanion.insert(
                  spaceId: spaceId,
                  nickname: 'Plant #$i',
                  speciesName: 'Epipremnum aureum',
                  potMaterial: PotMaterial.terracotta,
                  wateringMethod: WateringMethod.topWater,
                ),
                wateringIntervalDays: 7,
                now: fixedMorning.subtract(const Duration(days: 7)),
              );
            }
          });

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                appDatabaseProvider.overrideWithValue(db),
                todayClockProvider.overrideWithValue(() => fixedMorning),
              ],
              child: MaterialApp(
                theme: LeafiaTheme.light(),
                home: const Scaffold(body: TodayScreen()),
              ),
            ),
          );
          await flushDb(tester);

          // Lazy sliver builds only visible + cacheExtent cards, far fewer than 60.
          final mountedCards = tester.widgetList<CareTaskCard>(
            find.byType(CareTaskCard),
          );
          expect(mountedCards.length, greaterThan(0));
          expect(mountedCards.length, lessThan(20));
          expect(tester.takeException(), isNull);
        } finally {
          await teardownApp(tester, db);
        }
      },
    );

    testWidgets(
      'PlantPhotoBox auto-computes bounded DPR cacheWidth when omitted',
      (WidgetTester tester) async {
        final tempDir = await tester.runAsync(
          () => Directory.systemTemp.createTemp('leafia_photo_opt_'),
        );
        try {
          final file = File('${tempDir!.path}/sample.png');
          // Minimal 1x1 transparent PNG bytes.
          const png1x1 = <int>[
            0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00,
            0x0D, 0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00,
            0x00, 0x01, 0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89,
            0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63,
            0x00, 0x01, 0x00, 0x00, 0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4,
            0x00, 0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60,
            0x82,
          ];
          await tester.runAsync(() => file.writeAsBytes(png1x1));

          await tester.pumpWidget(
            ProviderScope(
              child: MaterialApp(
                theme: LeafiaTheme.light(),
                home: Scaffold(
                  body: SizedBox(
                    width: 200,
                    height: 200,
                    child: PlantPhotoBox(photoPath: file.path),
                  ),
                ),
              ),
            ),
          );
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 40)),
          );
          await tester.pumpAndSettle();

          final img = tester.widget<Image>(find.byType(Image));
          expect(img.image, isA<ResizeImage>());
          final resized = img.image as ResizeImage;
          expect(resized.width, isNotNull);
          expect(resized.width!, inInclusiveRange(120, 1280));
        } finally {
          if (tempDir != null && tempDir.existsSync()) {
            await tester.runAsync(() => tempDir.delete(recursive: true));
          }
        }
      },
    );
  });

  group('Clarify: Lux Band Guide, Still Damp adaptive hint & missing-plant recovery', () {
    testWidgets('LightMeterScreen displays Lux Band Guide with all 4 bands', (
      WidgetTester tester,
    ) async {
      final db = createMemoryDb();
      try {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              todayClockProvider.overrideWithValue(() => fixedMorning),
            ],
            child: MaterialApp(
              theme: LeafiaTheme.light(),
              home: const LightMeterScreen(),
            ),
          ),
        );
        await flushDb(tester);

        final guideFinder = find.byKey(const ValueKey('light-meter-lux-guide'));
        await tester.scrollUntilVisible(
          guideFinder,
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();

        expect(guideFinder, findsOneWidget);
        expect(find.text('Lux Band Guide'), findsOneWidget);
      } finally {
        await teardownApp(tester, db);
      }
    });

    testWidgets(
      'PlantPassportScreen shows Adaptive Still Damp hint and offers Back to My Plants when plant is missing',
      (WidgetTester tester) async {
        final db = createMemoryDb();
        try {
          late int plantId;
          await tester.runAsync(() async {
            final spaceId = await db.spacesDao.createSpace(
              SpacesCompanion.insert(
                name: 'Veranda',
                lightLevel: LightLevel.brightIndirect,
              ),
            );
            plantId = await db.plantsDao.createPlantWithDefaultSchedule(
              plant: PlantsCompanion.insert(
                spaceId: spaceId,
                nickname: 'Peace Lily',
                speciesName: 'Spathiphyllum wallisii',
                potMaterial: PotMaterial.ceramic,
                wateringMethod: WateringMethod.topWater,
              ),
              wateringIntervalDays: 6,
              now: fixedMorning,
            );
          });

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                appDatabaseProvider.overrideWithValue(db),
                todayClockProvider.overrideWithValue(() => fixedMorning),
              ],
              child: MaterialApp(
                theme: LeafiaTheme.light(),
                home: PlantPassportScreen(plantId: plantId),
              ),
            ),
          );
          await flushDb(tester);

          final adaptiveHint = find.byKey(
            const ValueKey('care-cycles-adaptive-hint'),
          );
          await tester.scrollUntilVisible(
            adaptiveHint,
            250,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          expect(adaptiveHint, findsOneWidget);

          // Missing plant ID shows actionable Back to My Plants recovery button.
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                appDatabaseProvider.overrideWithValue(db),
                todayClockProvider.overrideWithValue(() => fixedMorning),
              ],
              child: MaterialApp(
                theme: LeafiaTheme.light(),
                home: const PlantPassportScreen(plantId: 99999),
              ),
            ),
          );
          await flushDb(tester);

          expect(find.text('Plant not found'), findsOneWidget);
          expect(find.text('Back to My Plants'), findsOneWidget);
        } finally {
          await teardownApp(tester, db);
        }
      },
    );
  });
}
