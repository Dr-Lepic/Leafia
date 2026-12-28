import 'dart:io';

import 'package:drift/drift.dart'
    show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/core/services/adaptive_watering_scheduler.dart';
import 'package:leafia/core/widgets/hold_to_act_button.dart';
import 'package:leafia/core/widgets/tactile_button.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/db/daos/recipes_dao.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:leafia/data/providers/database_providers.dart';
import 'package:leafia/data/providers/settings_providers.dart';
import 'package:leafia/data/seed/demo_seed.dart';
import 'package:leafia/features/plant_passport/plant_passport_screen.dart';
import 'package:leafia/features/plant_passport/widgets/plant_photo_box.dart';
import 'package:leafia/features/plants/my_plants_screen.dart';
import 'package:leafia/features/plants/widgets/plant_grid_card.dart';
import 'package:leafia/features/propagate/propagate_screen.dart';
import 'package:leafia/features/propagate/widgets/add_edit_cutting_sheet.dart';
import 'package:leafia/features/recipes/recipes_screen.dart';
import 'package:leafia/features/settings/settings_screen.dart';
import 'package:leafia/features/settings/widgets/settings_section_card.dart';
import 'package:leafia/features/today/today_screen.dart';
import 'package:leafia/features/today/widgets/care_task_card.dart';
import 'package:leafia/features/today/widgets/completed_today_accordion.dart';
import 'package:leafia/features/today/widgets/quick_action_sheet.dart';
import 'package:leafia/features/today/widgets/space_filter_pills.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FixedSeasonalRhythmNotifier extends SeasonalRhythmNotifier {
  _FixedSeasonalRhythmNotifier(this._rhythm);

  final SeasonalRhythm _rhythm;

  @override
  Future<SeasonalRhythm> build() async => _rhythm;
}

void main() {
  final fixedNow = DateTime(2026, 12, 10, 10, 0);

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

  group('F1: Full Dark Botanical theme propagation across tabs & detail views', () {
    testWidgets(
      'Today, My Plants, Propagate, Recipes, Plant Passport, and Settings use LeafiaDarkColors in dark mode',
      timeout: const Timeout(Duration(seconds: 30)),
      (WidgetTester tester) async {
        final db = createMemoryDb();
        try {
          late int plantId;
          await tester.runAsync(() async {
            await DemoSeed.seedSampleData(db, now: fixedNow);
            final plants = await db.plantsDao.watchAllPlants().first;
            plantId = plants.first.id;
          });

          Widget wrapDark(Widget child) {
            return ProviderScope(
              overrides: [
                appDatabaseProvider.overrideWithValue(db),
                todayClockProvider.overrideWithValue(() => fixedNow),
              ],
              child: MaterialApp(
                theme: LeafiaTheme.light(),
                darkTheme: LeafiaTheme.dark(),
                themeMode: ThemeMode.dark,
                home: Scaffold(body: child),
              ),
            );
          }

          // 1. TodayScreen dark heading contrast
          await tester.pumpWidget(wrapDark(const TodayScreen()));
          await flushDb(tester);
          final greetingText = tester.widget<Text>(find.text('Good Morning'));
          expect(greetingText.style?.color, LeafiaDarkColors.onCanvas);

          // 2. MyPlantsScreen dark heading contrast + PlantPhotoBox with cacheWidth (F6)
          await tester.pumpWidget(wrapDark(const MyPlantsScreen()));
          await flushDb(tester);
          final plantsHeading = tester.widget<Text>(find.text('My Plants'));
          expect(plantsHeading.style?.color, LeafiaDarkColors.onCanvas);
          final gridPhotoBox = tester.widget<PlantPhotoBox>(
            find
                .descendant(
                  of: find.byType(PlantGridCard).first,
                  matching: find.byType(PlantPhotoBox),
                )
                .first,
          );
          expect(gridPhotoBox.cacheWidth, isNotNull);
          expect(gridPhotoBox.cacheWidth!, greaterThan(0));

          // 3. PropagateScreen dark canvas (no hardcoded creamCanvas)
          await tester.pumpWidget(wrapDark(const PropagateScreen()));
          await flushDb(tester);
          final propagateBg = tester.widget<ColoredBox>(
            find
                .descendant(
                  of: find.byType(PropagateScreen),
                  matching: find.byType(ColoredBox),
                )
                .first,
          );
          expect(propagateBg.color, LeafiaDarkColors.canvas);

          // 4. RecipesScreen dark canvas (no hardcoded creamCanvas)
          await tester.pumpWidget(wrapDark(const RecipesScreen()));
          await flushDb(tester);
          final recipesBg = tester.widget<ColoredBox>(
            find
                .descendant(
                  of: find.byType(RecipesScreen),
                  matching: find.byType(ColoredBox),
                )
                .first,
          );
          expect(recipesBg.color, LeafiaDarkColors.canvas);

          // 5. PlantPassportScreen dark Scaffold canvas
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                appDatabaseProvider.overrideWithValue(db),
                todayClockProvider.overrideWithValue(() => fixedNow),
              ],
              child: MaterialApp(
                theme: LeafiaTheme.light(),
                darkTheme: LeafiaTheme.dark(),
                themeMode: ThemeMode.dark,
                home: PlantPassportScreen(plantId: plantId),
              ),
            ),
          );
          await flushDb(tester);
          final passportScaffold = tester.widget<Scaffold>(
            find.byType(Scaffold).first,
          );
          expect(passportScaffold.backgroundColor, LeafiaDarkColors.canvas);

          // 6. SettingsScreen dark SettingsSectionCard surfaces
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                appDatabaseProvider.overrideWithValue(db),
                todayClockProvider.overrideWithValue(() => fixedNow),
              ],
              child: MaterialApp(
                theme: LeafiaTheme.light(),
                darkTheme: LeafiaTheme.dark(),
                themeMode: ThemeMode.dark,
                home: const SettingsScreen(),
              ),
            ),
          );
          await flushDb(tester);
          final sectionContainers = tester
              .widgetList<Container>(
                find.descendant(
                  of: find.byType(SettingsSectionCard),
                  matching: find.byType(Container),
                ),
              )
              .where((c) {
                final dec = c.decoration;
                return dec is BoxDecoration &&
                    dec.color == LeafiaDarkColors.surfaceCard &&
                    dec.borderRadius == LeafiaRadii.borderXl;
              });
          expect(sectionContainers, isNotEmpty);
        } finally {
          await teardownApp(tester, db);
        }
      },
    );
  });

  group('F2: Seasonal Care Rhythm wired end-to-end into CareDao & TodayScreen', () {
    testWidgets(
      'Monsoon–Winter stretches nextDueAt by +25% and shows seasonal badge on TodayScreen',
      timeout: const Timeout(Duration(seconds: 20)),
      (WidgetTester tester) async {
        final db = createMemoryDb();
        try {
          late int scheduleId;
          await tester.runAsync(() async {
            final spaceId = await db.spacesDao.createSpace(
              SpacesCompanion.insert(
                name: 'Veranda',
                lightLevel: LightLevel.brightIndirect,
              ),
            );
            final plantId = await db.plantsDao.createPlant(
              PlantsCompanion.insert(
                spaceId: spaceId,
                nickname: 'Monstera Deliciosa',
                speciesName: 'Monstera deliciosa',
                potMaterial: PotMaterial.terracotta,
                wateringMethod: WateringMethod.topWater,
              ),
            );
            scheduleId = await db.careDao.createSchedule(
              CareSchedulesCompanion.insert(
                plantId: plantId,
                taskType: CareTaskType.water,
                intervalDays: 8,
                nextDueAt: AdaptiveWateringScheduler.dateOnly(fixedNow),
              ),
            );
          });

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                appDatabaseProvider.overrideWithValue(db),
                todayClockProvider.overrideWithValue(() => fixedNow),
                seasonalRhythmProvider.overrideWith(
                  () => _FixedSeasonalRhythmNotifier(
                    SeasonalRhythm.monsoonWinter,
                  ),
                ),
              ],
              child: MaterialApp(
                theme: LeafiaTheme.light(),
                home: MediaQuery(
                  data: const MediaQueryData(disableAnimations: true),
                  child: const Scaffold(body: TodayScreen()),
                ),
              ),
            ),
          );
          await flushDb(tester);

          expect(
            find.byKey(const ValueKey('today-seasonal-badge')),
            findsOneWidget,
          );
          expect(find.textContaining('Monsoon–Winter'), findsOneWidget);

          await tester.tap(find.byType(HoldToActButton).first);
          await flushDb(tester);

          final updated = await tester.runAsync(() async {
            final all = await db.select(db.careSchedules).get();
            return all.firstWhere((s) => s.id == scheduleId);
          });
          // Base 8d * 1.25 = 10 days from Dec 10 -> Dec 20.
          expect(
            AdaptiveWateringScheduler.dateOnly(updated!.nextDueAt),
            DateTime(2026, 12, 20),
          );
        } finally {
          await teardownApp(tester, db);
        }
      },
    );
  });

  group('F3: TactileButton keyboard activation & CareTaskCard InkWell', () {
    testWidgets(
      'TactileButton activates on Enter and Space keyboard shortcuts',
      (WidgetTester tester) async {
        var presses = 0;
        await tester.pumpWidget(
          MaterialApp(
            theme: LeafiaTheme.light(),
            home: Scaffold(
              body: Center(
                child: TactileButton(
                  label: 'Mark Rotated',
                  onPressed: () => presses++,
                ),
              ),
            ),
          ),
        );

        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pump();
        expect(presses, 1);

        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pump();
        expect(presses, 2);
      },
    );
  });

  group('F4 & F5: Navigation IA, QuickActionSheet direct Add Cutting, and Snooze Undo', () {
    testWidgets(
      'TodayHeader exposes >=48dp Settings button, MyPlants exposes labeled Tools button, and QuickActionSheet Add Cutting opens AddEditCuttingSheet directly',
      timeout: const Timeout(Duration(seconds: 20)),
      (WidgetTester tester) async {
        final db = createMemoryDb();
        try {
          await tester.runAsync(() => DemoSeed.seedSampleData(db, now: fixedNow));

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                appDatabaseProvider.overrideWithValue(db),
                todayClockProvider.overrideWithValue(() => fixedNow),
              ],
              child: MaterialApp(
                theme: LeafiaTheme.light(),
                home: const Scaffold(body: TodayScreen()),
              ),
            ),
          );
          await flushDb(tester);

          // TodayHeader Settings button >= 48x48
          final settingsFinder = find.byKey(
            const ValueKey('today-settings-button'),
          );
          expect(settingsFinder, findsOneWidget);
          final settingsSize = tester.getSize(settingsFinder);
          expect(settingsSize.width, greaterThanOrEqualTo(48));
          expect(settingsSize.height, greaterThanOrEqualTo(48));

          // SpaceFilterPills >= 48dp height (F7)
          final allSpacesPill = find
              .descendant(
                of: find.byType(SpaceFilterPills),
                matching: find.byType(InkWell),
              )
              .first;
          expect(
            tester.getSize(allSpacesPill).height,
            greaterThanOrEqualTo(48),
          );

          // CareTaskCard uses InkWell instead of raw GestureDetector (F3)
          expect(
            find.descendant(
              of: find.byType(CareTaskCard).first,
              matching: find.byType(InkWell),
            ),
            findsWidgets,
          );

          // QuickActionSheet trimmed to 4 tiles and Add Cutting opens AddEditCuttingSheet
          await tester.tap(find.bySemanticsLabel('Quick add'));
          await flushDb(tester);
          expect(find.byType(QuickActionSheet), findsOneWidget);
          expect(find.text('Add Plant'), findsOneWidget);
          expect(find.text('Add Cutting'), findsOneWidget);
          expect(find.text('Log Ad-hoc Care'), findsOneWidget);
          expect(find.text('Botanical Tools & Lens'), findsOneWidget);
          expect(find.text('Sick Plant Doctor'), findsNothing);

          await tester.tap(find.text('Add Cutting'));
          await tester.pumpAndSettle();
          expect(find.byType(AddEditCuttingSheet), findsOneWidget);

          // MyPlants exposes labeled Tools button
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                appDatabaseProvider.overrideWithValue(db),
                todayClockProvider.overrideWithValue(() => fixedNow),
              ],
              child: MaterialApp(
                theme: LeafiaTheme.light(),
                home: const Scaffold(body: MyPlantsScreen()),
              ),
            ),
          );
          await flushDb(tester);
          expect(
            find.byKey(const ValueKey('my-plants-tools-button')),
            findsOneWidget,
          );
          expect(find.text('Tools'), findsOneWidget);
        } finally {
          await teardownApp(tester, db);
        }
      },
    );

    testWidgets(
      'Still Damp and Snooze show Undo snackbar that restores schedule and removes snooze log',
      timeout: const Timeout(Duration(seconds: 20)),
      (WidgetTester tester) async {
        final db = createMemoryDb();
        try {
          late int waterScheduleId;
          await tester.runAsync(() async {
            final spaceId = await db.spacesDao.createSpace(
              SpacesCompanion.insert(
                name: 'Living Room',
                lightLevel: LightLevel.mediumIndirect,
              ),
            );
            final plantId = await db.plantsDao.createPlant(
              PlantsCompanion.insert(
                spaceId: spaceId,
                nickname: 'Peace Lily',
                speciesName: 'Spathiphyllum wallisii',
                potMaterial: PotMaterial.ceramic,
                wateringMethod: WateringMethod.topWater,
              ),
            );
            waterScheduleId = await db.careDao.createSchedule(
              CareSchedulesCompanion.insert(
                plantId: plantId,
                taskType: CareTaskType.water,
                intervalDays: 5,
                nextDueAt: AdaptiveWateringScheduler.dateOnly(fixedNow),
              ),
            );
          });

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                appDatabaseProvider.overrideWithValue(db),
                todayClockProvider.overrideWithValue(() => fixedNow),
              ],
              child: MaterialApp(
                theme: LeafiaTheme.light(),
                home: const Scaffold(body: TodayScreen()),
              ),
            ),
          );
          await flushDb(tester);

          await tester.tap(find.text('Still Damp'));
          await flushDb(tester);

          expect(find.text('Undo'), findsOneWidget);
          var schedule = await tester.runAsync(() async {
            final all = await db.select(db.careSchedules).get();
            return all.firstWhere((s) => s.id == waterScheduleId);
          });
          expect(schedule!.snoozeCountCurrentCycle, 1);

          await tester.tap(find.text('Undo'));
          await flushDb(tester);

          schedule = await tester.runAsync(() async {
            final all = await db.select(db.careSchedules).get();
            return all.firstWhere((s) => s.id == waterScheduleId);
          });
          final logs = await tester.runAsync(
            () => db.select(db.careLogs).get(),
          );
          expect(schedule!.snoozeCountCurrentCycle, 0);
          expect(
            AdaptiveWateringScheduler.dateOnly(schedule.nextDueAt),
            AdaptiveWateringScheduler.dateOnly(fixedNow),
          );
          expect(logs, isEmpty);
        } finally {
          await teardownApp(tester, db);
        }
      },
    );
  });

  group('F7, F8 & F9: Accordion 48dp Undo, plain-language errors, and Android predictive back', () {
    testWidgets(
      'CompletedTodayAccordion Undo button meets >=48dp height',
      timeout: const Timeout(Duration(seconds: 15)),
      (WidgetTester tester) async {
        final db = createMemoryDb();
        try {
          await tester.runAsync(() async {
            await DemoSeed.seedSampleData(db, now: fixedNow);
            final due = await db.careDao.watchDueSchedules(asOf: fixedNow).first;
            await db.careDao.completeScheduleTaskWithReceipt(
              due.first.schedule.id,
              now: fixedNow,
            );
          });

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                appDatabaseProvider.overrideWithValue(db),
                todayClockProvider.overrideWithValue(() => fixedNow),
              ],
              child: MaterialApp(
                theme: LeafiaTheme.light(),
                home: const Scaffold(body: TodayScreen()),
              ),
            ),
          );
          await flushDb(tester);

          final completedFinder = find.textContaining('Completed Today');
          await tester.scrollUntilVisible(
            completedFinder,
            250,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          await tester.tap(completedFinder);
          await tester.pumpAndSettle();

          final undoBtns = find.descendant(
            of: find.byType(CompletedTodayAccordion),
            matching: find.byType(TextButton),
          );
          expect(undoBtns, findsWidgets);
          expect(
            tester.getSize(undoBtns.first).height,
            greaterThanOrEqualTo(48),
          );
        } finally {
          await teardownApp(tester, db);
        }
      },
    );

    testWidgets(
      'RecipesScreen hides raw exception text and shows Retry button on error',
      timeout: const Timeout(Duration(seconds: 15)),
      (WidgetTester tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              soilMixesStreamProvider.overrideWith(
                (ref) => Stream<List<SoilMixWithIngredients>>.error(
                  Exception('SQLITE_INTERNAL_DIAGNOSTIC_LEAK'),
                ),
              ),
              recentFeedingLogsStreamProvider.overrideWith(
                (ref) => Stream.value(const <FeedingLogEntry>[]),
              ),
            ],
            child: MaterialApp(
              theme: LeafiaTheme.light(),
              home: const Scaffold(body: RecipesScreen()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('SQLITE_INTERNAL_DIAGNOSTIC_LEAK'), findsNothing);
        expect(find.textContaining('Could not load soil mixes'), findsOneWidget);
        expect(find.text('Retry'), findsOneWidget);
      },
    );

    test('AndroidManifest enables Android 14+ predictive back callback', () {
      final manifest = File('android/app/src/main/AndroidManifest.xml');
      expect(manifest.existsSync(), isTrue);
      expect(
        manifest.readAsStringSync(),
        contains('android:enableOnBackInvokedCallback="true"'),
      );
    });
  });
}
