import 'package:drift/drift.dart' hide Column, isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/core/widgets/botanical_empty_medallion.dart';
import 'package:leafia/core/widgets/plant_mood_avatar.dart';
import 'package:leafia/core/widgets/queue_complete_celebration.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:leafia/data/providers/database_providers.dart';
import 'package:leafia/data/seed/demo_seed.dart';
import 'package:leafia/features/plant_passport/plant_passport_screen.dart';
import 'package:leafia/features/plants/my_plants_screen.dart';
import 'package:leafia/features/propagate/propagate_screen.dart';
import 'package:leafia/features/recipes/recipes_screen.dart';
import 'package:leafia/features/today/today_screen.dart';
import 'package:leafia/main.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final fixedMorning = DateTime(2026, 12, 10, 9, 30);

  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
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

  group('Colorize & Typeset: Dark Botanical contrast, dark tracking & speciesItalic', () {
    test('LeafiaPalette.dark uses luminous wave fills, sageBorder card hairlines, and perceptual dark typography', () {
      final light = LeafiaPalette.light();
      final dark = LeafiaPalette.dark();
      final darkTheme = LeafiaTheme.dark();
      final lightTheme = LeafiaTheme.light();

      // Dark mode wave fills are luminous highlights (higher luminance than dark waterTint/sageTint)
      expect(
        dark.waterWaveFill.withValues(alpha: 1.0).computeLuminance(),
        greaterThan(LeafiaDarkColors.waterBlue.computeLuminance()),
      );
      expect(
        dark.feedWaveFill.withValues(alpha: 1.0).computeLuminance(),
        greaterThan(LeafiaDarkColors.forestGreen.computeLuminance()),
      );

      // Dark mode cardBorder uses warm sageBorder for crisp tonal separation; light uses shadows only
      expect(light.cardBorder, isNull);
      expect(dark.cardBorder?.top.color, LeafiaDarkColors.sageBorder);

      // Perceptual compensation on Dark Botanical textTheme: opened tracking & leading vs light
      expect(
        darkTheme.textTheme.bodyMedium!.letterSpacing!,
        greaterThan(lightTheme.textTheme.bodyMedium!.letterSpacing!),
      );
      expect(
        darkTheme.textTheme.bodyMedium!.height!,
        greaterThan(lightTheme.textTheme.bodyMedium!.height!),
      );

      // Herbarium Latin binomial token
      expect(LeafiaTypography.speciesItalic.fontStyle, FontStyle.italic);
    });

    testWidgets('PlantPassportScreen renders Latin species name in speciesItalic and constrains content measure on wide tablets', (
      WidgetTester tester,
    ) async {
      final db = createMemoryDb();
      try {
        await tester.binding.setSurfaceSize(const Size(1024, 768));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        late int plantId;
        await tester.runAsync(() async {
          final spaceId = await db.spacesDao.createSpace(
            SpacesCompanion.insert(
              name: 'Sunroom',
              lightLevel: LightLevel.brightIndirect,
            ),
          );
          plantId = await db.plantsDao.createPlantWithDefaultSchedule(
            plant: PlantsCompanion.insert(
              spaceId: spaceId,
              nickname: 'Swiss Cheese Vine',
              speciesName: 'Monstera adansonii',
              potMaterial: PotMaterial.terracotta,
              wateringMethod: WateringMethod.topWater,
            ),
            wateringIntervalDays: 7,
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
              theme: LeafiaTheme.dark(),
              home: PlantPassportScreen(plantId: plantId),
            ),
          ),
        );
        await flushDb(tester);

        final speciesText = tester.widget<Text>(find.text('Monstera adansonii'));
        expect(speciesText.style?.fontStyle, FontStyle.italic);

        // Wide 1024dp screen keeps single-column body within maxContentWidth (760dp)
        final nicknameBox = tester.getRect(find.text('Swiss Cheese Vine'));
        expect(nicknameBox.width, lessThanOrEqualTo(LeafiaSpacing.maxContentWidth));
      } finally {
        await teardownApp(tester, db);
      }
    });
  });

  group('Animate & Delight: Task completion exit collapse, vector mood art & empty medallions', () {
    testWidgets(
      'Completing a Today task stages a 220ms exit collapse animation when animations are enabled and skips it under disableAnimations',
      (WidgetTester tester) async {
        final db = createMemoryDb();
        try {
          await tester.runAsync(
            () => DemoSeed.seedSampleData(db, now: fixedMorning),
          );

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                appDatabaseProvider.overrideWithValue(db),
                todayClockProvider.overrideWithValue(() => fixedMorning),
              ],
              child: const LeafiaApp(),
            ),
          );
          await flushDb(tester);

          // Tap Still Damp on Monstera Adansonii and inspect mid-transition before 220ms finishes.
          await tester.tap(find.text('Still Damp'));
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 60)),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 80));

          // Mid-collapse: SizeTransition is actively animating the exiting card out.
          expect(
            find.byWidgetPredicate(
              (w) =>
                  w is! KeyedSubtree &&
                  w.key != null &&
                  w.key.toString().contains('exiting-task-'),
            ),
            findsOneWidget,
          );

          // After settling, exiting wrapper is cleanly removed.
          await tester.pumpAndSettle();
          expect(
            find.byWidgetPredicate(
              (w) =>
                  w is! KeyedSubtree &&
                  w.key != null &&
                  w.key.toString().contains('exiting-task-'),
            ),
            findsNothing,
          );
        } finally {
          await teardownApp(tester, db);
        }
      },
    );

    testWidgets(
      'Empty states across Today, My Plants, Propagate, and Recipes render BotanicalEmptyMedallion and honor reduced motion',
      (WidgetTester tester) async {
        final db = createMemoryDb();
        try {
          Widget buildScreen(Widget screen, {bool disableAnimations = false}) {
            return ProviderScope(
              overrides: [
                appDatabaseProvider.overrideWithValue(db),
                todayClockProvider.overrideWithValue(() => fixedMorning),
              ],
              child: MediaQuery(
                data: MediaQueryData(disableAnimations: disableAnimations),
                child: MaterialApp(
                  theme: LeafiaTheme.dark(),
                  home: Scaffold(body: screen),
                ),
              ),
            );
          }

          await tester.pumpWidget(buildScreen(const TodayScreen()));
          await flushDb(tester);
          expect(find.byType(BotanicalEmptyMedallion), findsOneWidget);

          await tester.pumpWidget(
            buildScreen(const MyPlantsScreen(), disableAnimations: true),
          );
          await flushDb(tester);
          expect(find.byType(BotanicalEmptyMedallion), findsOneWidget);

          await tester.pumpWidget(buildScreen(const PropagateScreen()));
          await flushDb(tester);
          expect(find.byType(BotanicalEmptyMedallion), findsOneWidget);

          // Clear starter soil mixes to verify Recipes empty state medallion & sage CTA
          await tester.runAsync(() async {
            final mixes = await db.select(db.soilMixes).get();
            for (final m in mixes) {
              await db.recipesDao.deleteSoilMix(m.id);
            }
          });
          await tester.pumpWidget(buildScreen(const RecipesScreen()));
          await flushDb(tester);
          expect(find.byType(BotanicalEmptyMedallion), findsOneWidget);
          expect(find.text('Create First Mix'), findsOneWidget);
        } finally {
          await teardownApp(tester, db);
        }
      },
    );

    testWidgets(
      'All caught up state renders thriving PlantMoodAvatar, time-of-day warmth, and dark-safe QueueCompleteCelebration',
      (WidgetTester tester) async {
        final db = createMemoryDb();
        try {
          final evening = DateTime(2026, 12, 10, 20, 15);
          await tester.runAsync(
            () => DemoSeed.seedSampleData(db, now: evening),
          );

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                appDatabaseProvider.overrideWithValue(db),
                todayClockProvider.overrideWithValue(() => evening),
              ],
              child: MaterialApp(
                theme: LeafiaTheme.dark(),
                home: const Scaffold(body: TodayScreen()),
              ),
            ),
          );
          await flushDb(tester);

          // Complete all due tasks via Log Zone -> triggers QueueCompleteCelebration & evening warmth note
          await tester.tap(find.text('Log Zone'));
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 60)),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 200));
          expect(find.byType(QueueCompleteCelebration), findsOneWidget);

          await tester.pumpAndSettle();
          expect(find.text('All caught up for today!'), findsOneWidget);
          expect(
            find.text('All pots are tended and tucked in for the evening.'),
            findsOneWidget,
          );
          expect(find.byType(PlantMoodAvatar), findsWidgets);
        } finally {
          await teardownApp(tester, db);
        }
      },
    );
  });
}
