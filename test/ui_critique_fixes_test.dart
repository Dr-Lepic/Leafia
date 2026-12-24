import 'dart:io';

import 'package:drift/drift.dart'
    show DatabaseConnection, Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leafia/app/router.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/core/services/photo_storage_service.dart';
import 'package:leafia/core/widgets/daylight_arc_widget.dart';
import 'package:leafia/core/widgets/hold_to_act_button.dart';
import 'package:leafia/core/widgets/plant_mood_avatar.dart';
import 'package:leafia/core/widgets/queue_complete_celebration.dart';
import 'package:leafia/core/widgets/tactile_button.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:leafia/data/providers/database_providers.dart';
import 'package:leafia/data/seed/demo_seed.dart';
import 'package:leafia/features/plant_passport/ghost_overlay_camera_screen.dart';
import 'package:leafia/features/plant_passport/plant_passport_screen.dart';
import 'package:leafia/features/plant_passport/widgets/care_cycle_editor_sheet.dart';
import 'package:leafia/features/plant_passport/widgets/growth_journal_strip.dart';
import 'package:leafia/features/plant_passport/widgets/growth_timeline_slider_sheet.dart';
import 'package:leafia/features/plant_passport/widgets/plant_photo_box.dart';
import 'package:leafia/features/plants/my_plants_screen.dart';
import 'package:leafia/features/plants/widgets/add_edit_plant_sheet.dart';
import 'package:leafia/features/plants/widgets/spaces_manager_sheet.dart';
import 'package:leafia/features/today/today_screen.dart';
import 'package:leafia/features/today/widgets/care_task_card.dart';
import 'package:leafia/features/today/widgets/quick_action_sheet.dart';
import 'package:leafia/features/today/widgets/today_header.dart';
import 'package:material_ui/material_ui.dart';

final Uint8List _valid1x1Png = Uint8List.fromList(const [
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
  0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
  0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x02, 0x00, 0x00, 0x00, 0x90, 0x77, 0x53,
  0xDE, 0x00, 0x00, 0x00, 0x0C, 0x49, 0x44, 0x41,
  0x54, 0x08, 0xD7, 0x63, 0x68, 0xA8, 0x98, 0x00,
  0x00, 0x01, 0xD3, 0x00, 0xE5, 0xFA, 0x8F, 0x6E,
  0xA5, 0x00, 0x00, 0x00, 0x00, 0x49, 0x45, 0x4E,
  0x44, 0xAE, 0x42, 0x60, 0x82,
]);

void main() {
  final fixedNow = DateTime(2026, 12, 10, 10, 0);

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

  group('F1: HoldToActButton accessibility & reduced motion', () {
    testWidgets(
      'completes via semantic tap and keyboard ActivateIntent',
      timeout: const Timeout(Duration(seconds: 15)),
      (WidgetTester tester) async {
        var semanticCompleted = 0;
        await tester.pumpWidget(
          MaterialApp(
            theme: LeafiaTheme.light(),
            home: Scaffold(
              body: Center(
                child: SizedBox(
                  width: 240,
                  child: HoldToActButton(
                    label: 'Hold to Water',
                    completedLabel: 'Watered',
                    icon: Icons.water_drop_rounded,
                    backgroundColor: LeafiaColors.waterBlueDeep,
                    lipColor: LeafiaColors.waterBlueLip,
                    fillColor: LeafiaColors.waterTint,
                    onCompleted: () => semanticCompleted++,
                  ),
                ),
              ),
            ),
          ),
        );

        final semanticsHandle = tester.ensureSemantics();
        tester.semantics.tap(find.semantics.byLabel('Hold to Water'));
        await tester.pumpAndSettle();
        expect(semanticCompleted, 1);
        expect(find.text('Watered'), findsOneWidget);
        semanticsHandle.dispose();

        // Keyboard activation on a fresh button
        var keyboardCompleted = 0;
        await tester.pumpWidget(
          MaterialApp(
            theme: LeafiaTheme.light(),
            home: Scaffold(
              body: Center(
                child: SizedBox(
                  width: 240,
                  child: HoldToActButton(
                    key: const ValueKey('kb-hold'),
                    label: 'Hold to Feed',
                    completedLabel: 'Fed',
                    icon: Icons.science_rounded,
                    backgroundColor: LeafiaColors.forestGreen,
                    lipColor: LeafiaColors.forestGreenLip,
                    fillColor: LeafiaColors.sageTint,
                    onCompleted: () => keyboardCompleted++,
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();

        expect(keyboardCompleted, 1);
        expect(find.text('Fed'), findsOneWidget);
      },
    );

    testWidgets(
      'honors MediaQuery.disableAnimations by completing immediately',
      timeout: const Timeout(Duration(seconds: 15)),
      (WidgetTester tester) async {
        var completed = 0;
        await tester.pumpWidget(
          MaterialApp(
            theme: LeafiaTheme.light(),
            home: MediaQuery(
              data: const MediaQueryData(disableAnimations: true),
              child: Scaffold(
                body: Center(
                  child: SizedBox(
                    width: 240,
                    child: HoldToActButton(
                      label: 'Hold to Water',
                      completedLabel: 'Watered',
                      icon: Icons.water_drop_rounded,
                      backgroundColor: LeafiaColors.waterBlueDeep,
                      lipColor: LeafiaColors.waterBlueLip,
                      fillColor: LeafiaColors.waterTint,
                      onCompleted: () => completed++,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Hold to Water'));
        await tester.pump();
        expect(completed, 1);
        expect(find.text('Watered'), findsOneWidget);
      },
    );
  });

  group('F2: PlantPhotoBox caching & CareTaskCard relative photo path', () {
    testWidgets(
      'CareTaskCard uses PlantPhotoBox to render relative stored photo',
      timeout: const Timeout(Duration(seconds: 15)),
      (WidgetTester tester) async {
        final db = createMemoryDb();
        Directory? tempDir;
        try {
          late PhotoStorageService storage;
          await tester.runAsync(() async {
            tempDir = await Directory.systemTemp.createTemp('leafia_f2_');
            storage = PhotoStorageService(
              documentsDirectoryProvider: () async => tempDir!,
              enableCompression: false,
            );
            final relativePath = await storage.savePhotoBytes(
              _valid1x1Png,
              prefix: 'cover',
            );
            await DemoSeed.seedSampleData(db, now: fixedNow);
            final dueTasks =
                await db.careDao.watchDueSchedules(asOf: fixedNow).first;
            await db.plantsDao.updatePlantFields(
              dueTasks.first.plant.id,
              PlantsCompanion(coverPhotoPath: Value(relativePath)),
            );
          });

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                appDatabaseProvider.overrideWithValue(db),
                todayClockProvider.overrideWithValue(() => fixedNow),
                photoStorageServiceProvider.overrideWithValue(storage),
              ],
              child: MaterialApp(
                theme: LeafiaTheme.light(),
                home: const Scaffold(body: TodayScreen()),
              ),
            ),
          );
          await flushDb(tester);
          await flushDb(tester);

          expect(
            find.descendant(
              of: find.byType(CareTaskCard),
              matching: find.byType(PlantPhotoBox),
            ),
            findsWidgets,
          );
          expect(
            find.descendant(
              of: find.byType(CareTaskCard),
              matching: find.byType(Image),
            ),
            findsWidgets,
          );
        } finally {
          await teardownApp(tester, db);
          if (tempDir != null) {
            await tester.runAsync(() async {
              if (await tempDir!.exists()) {
                await tempDir!.delete(recursive: true);
              }
            });
          }
        }
      },
    );
  });

  group('F3 & F4: Unified AddEditPlantSheet & QuickActionSheet ad-hoc picker', () {
    testWidgets(
      'PlantPassport edit opens AddEditPlantSheet',
      timeout: const Timeout(Duration(seconds: 15)),
      (WidgetTester tester) async {
        final db = createMemoryDb();
        try {
          late int plantId;
          await tester.runAsync(() async {
            await DemoSeed.seedSampleData(db, now: fixedNow);
            final plants = await db.plantsDao.watchAllPlants().first;
            plantId = plants.first.id;
          });

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                appDatabaseProvider.overrideWithValue(db),
                todayClockProvider.overrideWithValue(() => fixedNow),
              ],
              child: MaterialApp(
                theme: LeafiaTheme.light(),
                home: PlantPassportScreen(plantId: plantId),
              ),
            ),
          );
          await flushDb(tester);

          await tester.tap(find.byTooltip('Edit plant details'));
          await tester.pumpAndSettle();

          expect(find.byType(AddEditPlantSheet), findsOneWidget);
          expect(find.text('Edit Plant'), findsOneWidget);
        } finally {
          await teardownApp(tester, db);
        }
      },
    );

    testWidgets(
      'QuickActionSheet Add Plant opens AddEditPlantSheet and Log Ad-hoc Care uses inline picker with Undo',
      timeout: const Timeout(Duration(seconds: 15)),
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
                home: Scaffold(
                  body: Builder(
                    builder: (context) => Center(
                      child: ElevatedButton(
                        onPressed: () {
                          showModalBottomSheet<void>(
                            context: context,
                            isScrollControlled: true,
                            builder: (_) => const QuickActionSheet(),
                          );
                        },
                        child: const Text('Open Quick'),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          await flushDb(tester);

          // 1. Add Plant opens AddEditPlantSheet directly
          await tester.tap(find.text('Open Quick'));
          await flushDb(tester);
          await tester.tap(find.text('Add Plant'));
          await tester.pumpAndSettle();
          expect(find.byType(AddEditPlantSheet), findsOneWidget);

          // Close AddEditPlantSheet
          await tester.tap(find.byTooltip('Close'));
          await tester.pumpAndSettle();

          // 2. Log Ad-hoc Care opens inline picker & logs with Undo
          final logsBefore = await tester.runAsync(
            () => db.careDao.watchCompletedLogsForDay(fixedNow).first,
          );
          final initialLogCount = logsBefore!.length;

          await tester.tap(find.text('Open Quick'));
          await flushDb(tester);
          await tester.tap(find.text('Log Ad-hoc Care'));
          await tester.pumpAndSettle();

          expect(find.byKey(const ValueKey('adhoc-care-picker')), findsOneWidget);
          await tester.tap(find.text('Mist'));
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const ValueKey('adhoc-care-submit')));
          await flushDb(tester);

          expect(find.textContaining('Logged Mist for'), findsOneWidget);
          expect(find.text('Undo'), findsOneWidget);

          var logs = await tester.runAsync(
            () => db.careDao.watchCompletedLogsForDay(fixedNow).first,
          );
          expect(logs!.length, initialLogCount + 1);

          // Tap Undo on snackbar
          await tester.tap(find.text('Undo'));
          await flushDb(tester);
          logs = await tester.runAsync(
            () => db.careDao.watchCompletedLogsForDay(fixedNow).first,
          );
          expect(logs!.length, initialLogCount);
        } finally {
          await teardownApp(tester, db);
        }
      },
    );
  });

  group('F5: >=48x48dp touch targets', () {
    testWidgets(
      'TactileButton compact & default and TodayHeader + are >=48x48',
      timeout: const Timeout(Duration(seconds: 15)),
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: LeafiaTheme.light(),
            home: Scaffold(
              body: Column(
                children: [
                  TodayHeader(
                    now: fixedNow,
                    weather: TodayWeatherContext(
                      temperatureC: 22,
                      humidityPercent: 60,
                      sunrise: DateTime(2026, 12, 10, 6, 0),
                      sunset: DateTime(2026, 12, 10, 18, 0),
                    ),
                    completedCount: 1,
                    totalCount: 3,
                    onQuickAddPressed: () {},
                  ),
                  TactileButton(
                    key: const ValueKey('compact-btn'),
                    label: 'Compact',
                    compact: true,
                    onPressed: () {},
                  ),
                  TactileButton(
                    key: const ValueKey('default-btn'),
                    label: 'Default',
                    onPressed: () {},
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final compactSize =
            tester.getSize(find.byKey(const ValueKey('compact-btn')));
        final defaultSize =
            tester.getSize(find.byKey(const ValueKey('default-btn')));
        final quickAddSize = tester.getSize(find.bySemanticsLabel('Quick add'));

        expect(compactSize.height, greaterThanOrEqualTo(48));
        expect(compactSize.width, greaterThanOrEqualTo(48));
        expect(defaultSize.height, greaterThanOrEqualTo(48));
        expect(quickAddSize.height, greaterThanOrEqualTo(48));
        expect(quickAddSize.width, greaterThanOrEqualTo(48));
      },
    );
  });

  group('F6: Font-scale safety & 360dp narrow layouts', () {
    testWidgets(
      'MyPlantsScreen, GrowthJournalStrip, and GrowthTimelineSliderSheet render cleanly at 360dp & 2.0x text scale',
      timeout: const Timeout(Duration(seconds: 15)),
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final db = createMemoryDb();
        try {
          late int plantId;
          await tester.runAsync(() async {
            await DemoSeed.seedSampleData(db, now: fixedNow);
            final plants = await db.plantsDao.watchAllPlants().first;
            plantId = plants.first.id;
          });

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                appDatabaseProvider.overrideWithValue(db),
                todayClockProvider.overrideWithValue(() => fixedNow),
              ],
              child: MaterialApp(
                theme: LeafiaTheme.light(),
                home: MediaQuery(
                  data: const MediaQueryData(
                    size: Size(360, 800),
                    textScaler: TextScaler.linear(2.0),
                  ),
                  child: const Scaffold(body: MyPlantsScreen()),
                ),
              ),
            ),
          );
          await flushDb(tester);
          expect(tester.takeException(), isNull);

          final photos = [
            GrowthPhoto(
              id: 1,
              plantId: plantId,
              filePath: 'nonexistent/a.png',
              takenAt: DateTime(2026, 11, 1),
              note: 'First leaf',
            ),
            GrowthPhoto(
              id: 2,
              plantId: plantId,
              filePath: 'nonexistent/b.png',
              takenAt: DateTime(2026, 12, 1),
              note: 'Second leaf',
            ),
          ];

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                appDatabaseProvider.overrideWithValue(db),
                todayClockProvider.overrideWithValue(() => fixedNow),
              ],
              child: MaterialApp(
                theme: LeafiaTheme.light(),
                home: MediaQuery(
                  data: const MediaQueryData(
                    size: Size(360, 800),
                    textScaler: TextScaler.linear(2.0),
                  ),
                  child: Scaffold(
                    body: ListView(
                      children: [
                        GrowthJournalStrip(
                          photos: photos,
                          onAddGhostPhoto: () {},
                          onTapPhoto: (_) {},
                          onComparePressed: () {},
                        ),
                        GrowthTimelineSliderSheet(
                          plantName: 'Monstera',
                          photos: photos,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        } finally {
          await teardownApp(tester, db);
        }
      },
    );
  });

  group('F7: Delete confirmation dialogs & individual Undo snackbars', () {
    testWidgets(
      'CareCycleEditorSheet requires confirmation before deleting',
      timeout: const Timeout(Duration(seconds: 15)),
      (WidgetTester tester) async {
        final db = createMemoryDb();
        try {
          late int plantId;
          late CareSchedule schedule;
          await tester.runAsync(() async {
            await DemoSeed.seedSampleData(db, now: fixedNow);
            final plants = await db.plantsDao.watchAllPlants().first;
            plantId = plants.first.id;
            final schedules =
                await db.careDao.watchSchedulesForPlant(plantId).first;
            schedule = schedules.first;
          });

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                appDatabaseProvider.overrideWithValue(db),
                todayClockProvider.overrideWithValue(() => fixedNow),
              ],
              child: MaterialApp(
                theme: LeafiaTheme.light(),
                home: Scaffold(
                  body: CareCycleEditorSheet(
                    plantId: plantId,
                    existingSchedule: schedule,
                  ),
                ),
              ),
            ),
          );
          await flushDb(tester);

          // Tap Delete -> dialog appears -> Cancel keeps schedule
          await tester.tap(find.text('Delete'));
          await tester.pumpAndSettle();
          expect(find.text('Delete Care Cycle?'), findsOneWidget);

          await tester.tap(find.text('Cancel'));
          await tester.pumpAndSettle();
          var remaining = await tester.runAsync(
            () => db.careDao.watchSchedulesForPlant(plantId).first,
          );
          expect(remaining!.any((s) => s.id == schedule.id), isTrue);

          // Tap Delete -> Confirm removes schedule
          await tester.tap(find.text('Delete'));
          await tester.pumpAndSettle();
          await tester.tap(
            find.descendant(
              of: find.byType(AlertDialog),
              matching: find.text('Delete'),
            ),
          );
          await flushDb(tester);
          remaining = await tester.runAsync(
            () => db.careDao.watchSchedulesForPlant(plantId).first,
          );
          expect(remaining!.any((s) => s.id == schedule.id), isFalse);
        } finally {
          await teardownApp(tester, db);
        }
      },
    );

    testWidgets(
      'SpacesManagerSheet requires confirmation before deleting empty space',
      timeout: const Timeout(Duration(seconds: 15)),
      (WidgetTester tester) async {
        final db = createMemoryDb();
        try {
          late int emptySpaceId;
          await tester.runAsync(() async {
            emptySpaceId = await db.spacesDao.createSpace(
              SpacesCompanion.insert(
                name: 'Guest Balcony',
                lightLevel: LightLevel.brightIndirect,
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
                home: const Scaffold(body: SpacesManagerSheet()),
              ),
            ),
          );
          await flushDb(tester);

          await tester.tap(find.byTooltip('Delete Guest Balcony'));
          await tester.pumpAndSettle();
          expect(find.text('Delete Space?'), findsOneWidget);

          await tester.tap(find.text('Cancel'));
          await tester.pumpAndSettle();
          var spaces = await tester.runAsync(
            () => db.spacesDao.watchAllSpaces().first,
          );
          expect(spaces!.any((s) => s.id == emptySpaceId), isTrue);

          await tester.tap(find.byTooltip('Delete Guest Balcony'));
          await tester.pumpAndSettle();
          await tester.tap(
            find.descendant(
              of: find.byType(AlertDialog),
              matching: find.text('Delete'),
            ),
          );
          await flushDb(tester);
          spaces = await tester.runAsync(
            () => db.spacesDao.watchAllSpaces().first,
          );
          expect(spaces!.any((s) => s.id == emptySpaceId), isFalse);
        } finally {
          await teardownApp(tester, db);
        }
      },
    );

    testWidgets(
      'TodayScreen individual task completion shows Undo snackbar and restores task',
      timeout: const Timeout(Duration(seconds: 15)),
      (WidgetTester tester) async {
        final db = createMemoryDb();
        try {
          late int initialDueCount;
          await tester.runAsync(() async {
            await DemoSeed.seedSampleData(db, now: fixedNow);
            final initialDue =
                await db.careDao.watchDueSchedules(asOf: fixedNow).first;
            initialDueCount = initialDue.length;
          });

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                appDatabaseProvider.overrideWithValue(db),
                todayClockProvider.overrideWithValue(() => fixedNow),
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

          await tester.tap(find.byType(HoldToActButton).first);
          await flushDb(tester);

          expect(find.text('Undo'), findsOneWidget);
          var afterComplete = await tester.runAsync(
            () => db.careDao.watchDueSchedules(asOf: fixedNow).first,
          );
          expect(afterComplete!.length, initialDueCount - 1);

          await tester.tap(find.text('Undo'));
          await flushDb(tester);

          final afterUndo = await tester.runAsync(
            () => db.careDao.watchDueSchedules(asOf: fixedNow).first,
          );
          expect(afterUndo!.length, initialDueCount);
        } finally {
          await teardownApp(tester, db);
        }
      },
    );
  });

  group('F8: Reduced motion & responsive tablet NavigationRail / grid columns', () {
    testWidgets(
      'DaylightArcWidget, PlantMoodAvatar, and QueueCompleteCelebration honor disableAnimations',
      timeout: const Timeout(Duration(seconds: 15)),
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: LeafiaTheme.light(),
            home: MediaQuery(
              data: const MediaQueryData(disableAnimations: true),
              child: Scaffold(
                body: Column(
                  children: [
                    DaylightArcWidget(
                      now: fixedNow,
                      sunrise: DateTime(2026, 12, 10, 6, 0),
                      sunset: DateTime(2026, 12, 10, 18, 0),
                    ),
                    const PlantMoodAvatar(mood: PlantMood.thriving),
                    const SizedBox(
                      width: 100,
                      height: 100,
                      child: QueueCompleteCelebration(triggerCount: 1),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        expect(
          find.descendant(
            of: find.byType(DaylightArcWidget),
            matching: find.byType(TweenAnimationBuilder<double>),
          ),
          findsNothing,
        );
        expect(
          find.descendant(
            of: find.byType(PlantMoodAvatar),
            matching: find.byType(TweenAnimationBuilder<double>),
          ),
          findsNothing,
        );
        expect(
          find.descendant(
            of: find.byType(QueueCompleteCelebration),
            matching: find.byType(CustomPaint),
          ),
          findsNothing,
        );
      },
    );

    testWidgets(
      'LeafiaShellScaffold uses NavigationRail and MyPlantsScreen uses 3 columns at >=600dp',
      timeout: const Timeout(Duration(seconds: 15)),
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(768, 1024);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final db = createMemoryDb();
        try {
          await tester.runAsync(() => DemoSeed.seedSampleData(db, now: fixedNow));

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                appDatabaseProvider.overrideWithValue(db),
                todayClockProvider.overrideWithValue(() => fixedNow),
              ],
              child: Consumer(
                builder: (context, ref, _) {
                  return MaterialApp.router(
                    theme: LeafiaTheme.light(),
                    routerConfig: ref.watch(routerProvider),
                  );
                },
              ),
            ),
          );
          await flushDb(tester);

          expect(find.byType(NavigationRail), findsOneWidget);
          await tester.tap(find.text('My Plants'));
          await flushDb(tester);

          final grid = tester.widget<SliverGrid>(find.byType(SliverGrid));
          final delegate =
              grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
          expect(delegate.crossAxisCount, 3);
        } finally {
          await teardownApp(tester, db);
        }
      },
    );
  });

  group('F15: GhostOverlayCameraScreen IME overflow fix', () {
    testWidgets(
      'renders without overflow when soft keyboard viewInsets are active',
      timeout: const Timeout(Duration(seconds: 15)),
      (WidgetTester tester) async {
        final db = createMemoryDb();
        try {
          late int plantId;
          await tester.runAsync(() async {
            await DemoSeed.seedSampleData(db, now: fixedNow);
            final plants = await db.plantsDao.watchAllPlants().first;
            plantId = plants.first.id;
          });

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                appDatabaseProvider.overrideWithValue(db),
                todayClockProvider.overrideWithValue(() => fixedNow),
              ],
              child: MaterialApp(
                theme: LeafiaTheme.light(),
                home: MediaQuery(
                  data: const MediaQueryData(
                    size: Size(360, 740),
                    viewInsets: EdgeInsets.only(bottom: 320),
                  ),
                  child: GhostOverlayCameraScreen(
                    plantId: plantId,
                    camerasProvider: () async => const [],
                  ),
                ),
              ),
            ),
          );
          await flushDb(tester);

          expect(find.byType(SingleChildScrollView), findsWidgets);
          expect(tester.takeException(), isNull);
        } finally {
          await teardownApp(tester, db);
        }
      },
    );
  });
}
