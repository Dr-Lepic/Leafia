import 'dart:io';

import 'package:drift/drift.dart' hide Column, isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/core/services/backup_service.dart';
import 'package:leafia/core/widgets/hold_to_act_button.dart';
import 'package:leafia/core/widgets/leafia_circle_icon_button.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:leafia/data/providers/database_providers.dart';
import 'package:leafia/data/seed/demo_seed.dart';
import 'package:leafia/features/plant_passport/widgets/growth_timeline_slider_sheet.dart';
import 'package:leafia/features/plants/my_plants_screen.dart';
import 'package:leafia/features/plants/widgets/add_edit_plant_sheet.dart';
import 'package:leafia/features/propagate/propagate_screen.dart';
import 'package:leafia/features/propagate/widgets/add_edit_cutting_sheet.dart';
import 'package:leafia/features/recipes/widgets/soil_mix_editor_sheet.dart';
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

  group('Onboard: Empty conservatory, filtered recovery & care rhythm tip', () {
    testWidgets(
      'empty Today shows Add Your First Plant, Load Sample Garden, species link, care tip dismiss, and Show All Spaces',
      (WidgetTester tester) async {
        final db = createMemoryDb();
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
          await flushDb(tester);

          expect(find.text('Your conservatory is quiet'), findsOneWidget);
          expect(find.text('Add Your First Plant'), findsOneWidget);
          expect(find.text('Load Sample Garden'), findsOneWidget);
          expect(find.text('Browse 90+ Offline Species'), findsOneWidget);

          // Tapping Add Your First Plant opens AddEditPlantSheet directly.
          await tester.tap(find.text('Add Your First Plant'));
          await tester.pumpAndSettle();
          expect(find.byType(AddEditPlantSheet), findsOneWidget);

          // Untouched sheet closes immediately without a discard dialog.
          await tester.tap(find.byTooltip('Close'));
          await tester.pumpAndSettle();
          expect(find.byType(AddEditPlantSheet), findsNothing);
          expect(find.text('Discard unsaved changes?'), findsNothing);

          // Load sample garden -> compact first-run tip appears and can be dismissed.
          await tester.tap(find.text('Load Sample Garden'));
          await flushDb(tester);

          expect(find.byKey(const ValueKey('today-first-run-tip')), findsOneWidget);
          await tester.tap(find.byKey(const ValueKey('dismiss-today-care-tip')));
          await tester.pumpAndSettle();
          expect(find.byKey(const ValueKey('today-first-run-tip')), findsNothing);

          // Filter to Living Room (empty queue) -> Show All Spaces recovers queue in 1 tap.
          await tester.tap(find.text('Living Room'));
          await flushDb(tester);
          expect(find.text('All caught up in this space'), findsOneWidget);
          final showAllBtn = find.byKey(
            const ValueKey('today-show-all-spaces-button'),
          );
          expect(showAllBtn, findsOneWidget);

          await tester.tap(showAllBtn);
          await flushDb(tester);
          expect(find.text('Monstera Adansonii'), findsOneWidget);
        } finally {
          await teardownApp(tester, db);
        }
      },
    );
  });

  group('Harden: Unsaved-draft discard guards on editor sheets', () {
    testWidgets(
      'AddEditPlantSheet prompts before discarding dirty edits and preserves text on Keep Editing',
      (WidgetTester tester) async {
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
                home: Scaffold(
                  body: Builder(
                    builder: (context) => ElevatedButton(
                      onPressed: () => showAddEditPlantSheet(context),
                      child: const Text('Open Plant Sheet'),
                    ),
                  ),
                ),
              ),
            ),
          );
          await flushDb(tester);

          await tester.tap(find.text('Open Plant Sheet'));
          await tester.pumpAndSettle();
          expect(find.byType(AddEditPlantSheet), findsOneWidget);

          // Type into Nickname field to dirty the form.
          final nicknameField = find.widgetWithText(TextFormField, 'Nickname');
          await tester.scrollUntilVisible(
            nicknameField,
            200,
            scrollable: find
                .descendant(
                  of: find.byType(Form),
                  matching: find.byType(Scrollable),
                )
                .first,
          );
          await tester.enterText(nicknameField, 'Calathea Orbifolia');
          await tester.pumpAndSettle();

          // Tapping Close prompts discard confirmation.
          await tester.tap(find.byTooltip('Close'));
          await tester.pumpAndSettle();
          expect(find.text('Discard unsaved changes?'), findsOneWidget);

          // Keep Editing returns to sheet with text preserved.
          await tester.tap(
            find.byKey(const ValueKey('unsaved-keep-editing-button')),
          );
          await tester.pumpAndSettle();
          expect(find.byType(AddEditPlantSheet), findsOneWidget);
          expect(find.text('Calathea Orbifolia'), findsOneWidget);

          // Close -> Discard closes the sheet.
          await tester.tap(find.byTooltip('Close'));
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const ValueKey('unsaved-discard-button')));
          await tester.pumpAndSettle();
          expect(find.byType(AddEditPlantSheet), findsNothing);
        } finally {
          await teardownApp(tester, db);
        }
      },
    );

    testWidgets(
      'AddEditCuttingSheet and SoilMixEditorSheet close cleanly when untouched and guard dirty edits',
      (WidgetTester tester) async {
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
                home: Scaffold(
                  body: Column(
                    children: [
                      Builder(
                        builder: (context) => ElevatedButton(
                          onPressed: () => showAddEditCuttingSheet(context),
                          child: const Text('Open Cutting Sheet'),
                        ),
                      ),
                      Builder(
                        builder: (context) => ElevatedButton(
                          onPressed: () => showSoilMixEditorSheet(context),
                          child: const Text('Open Soil Sheet'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
          await flushDb(tester);

          // 1) Cutting sheet: untouched closes immediately, dirty prompts.
          await tester.tap(find.text('Open Cutting Sheet'));
          await tester.pumpAndSettle();
          await tester.tap(find.byTooltip('Close'));
          await tester.pumpAndSettle();
          expect(find.byType(AddEditCuttingSheet), findsNothing);

          await tester.tap(find.text('Open Cutting Sheet'));
          await tester.pumpAndSettle();
          await tester.enterText(
            find.byType(TextFormField).first,
            'Pothos Node #7',
          );
          await tester.pumpAndSettle();
          await tester.tap(find.byTooltip('Close'));
          await tester.pumpAndSettle();
          expect(find.text('Discard unsaved changes?'), findsOneWidget);
          await tester.tap(find.byKey(const ValueKey('unsaved-discard-button')));
          await tester.pumpAndSettle();
          expect(find.byType(AddEditCuttingSheet), findsNothing);

          // 2) Soil mix sheet: untouched closes immediately, dirty prompts.
          await tester.tap(find.text('Open Soil Sheet'));
          await tester.pumpAndSettle();
          await tester.tap(find.byIcon(Icons.close_rounded));
          await tester.pumpAndSettle();
          expect(find.byType(SoilMixEditorSheet), findsNothing);

          await tester.tap(find.text('Open Soil Sheet'));
          await tester.pumpAndSettle();
          await tester.enterText(
            find.byType(TextField).first,
            'Chunky Aroid Mix',
          );
          await tester.pumpAndSettle();
          await tester.tap(find.byIcon(Icons.close_rounded));
          await tester.pumpAndSettle();
          expect(find.text('Discard unsaved changes?'), findsOneWidget);
          await tester.tap(find.byKey(const ValueKey('unsaved-discard-button')));
          await tester.pumpAndSettle();
          expect(find.byType(SoilMixEditorSheet), findsNothing);
        } finally {
          await teardownApp(tester, db);
        }
      },
    );
  });

  group('Harden: Multi-touch hold safety, backup guards, double-tap & RTL', () {
    testWidgets(
      'HoldToActButton ignores secondary pointer lift mid-hold and recovers after pointer cancel',
      (WidgetTester tester) async {
        var completions = 0;

        await tester.pumpWidget(
          MaterialApp(
            theme: LeafiaTheme.light(),
            home: Scaffold(
              body: Center(
                child: HoldToActButton(
                  label: 'Hold to Water',
                  completedLabel: 'Watered',
                  icon: Icons.water_drop_rounded,
                  backgroundColor: LeafiaColors.waterBlueDeep,
                  lipColor: LeafiaColors.waterBlueLip,
                  fillColor: LeafiaColors.waterTint,
                  holdDuration: const Duration(milliseconds: 400),
                  onCompleted: () => completions++,
                ),
              ),
            ),
          ),
        );

        final center = tester.getCenter(find.text('Hold to Water'));

        // First gesture cancelled mid-hold -> should NOT complete and should recover cleanly.
        final cancelledGesture = await tester.startGesture(center, pointer: 1);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 150));
        await cancelledGesture.cancel();
        await tester.pumpAndSettle();
        expect(completions, 0);

        // Next hold with a secondary finger landing and lifting mid-hold -> primary completes!
        final primaryGesture = await tester.startGesture(center, pointer: 2);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 120));
        final secondaryGesture = await tester.startGesture(
          center + const Offset(10, 0),
          pointer: 3,
        );
        await tester.pump(const Duration(milliseconds: 80));
        await secondaryGesture.up();
        await tester.pump(const Duration(milliseconds: 260));
        await primaryGesture.up();
        await tester.pumpAndSettle();

        expect(completions, 1);
        expect(find.text('Watered'), findsOneWidget);
      },
    );

    test('BackupService rejects 0-byte and corrupt non-ZIP archives cleanly', () async {
      final tempDir = await Directory.systemTemp.createTemp('leafia_harden_');
      try {
        final service = BackupService(
          documentsDirectoryProvider: () async => tempDir,
        );

        final emptyFile = File('${tempDir.path}/empty.zip')
          ..writeAsBytesSync(const <int>[]);
        await expectLater(
          service.inspectBackup(emptyFile),
          throwsA(
            isA<BackupException>().having(
              (e) => e.message,
              'message',
              contains('empty'),
            ),
          ),
        );

        final garbageFile = File('${tempDir.path}/corrupt.zip')
          ..writeAsStringSync('not a zip archive at all');
        await expectLater(
          service.inspectBackup(garbageFile),
          throwsA(
            isA<BackupException>().having(
              (e) => e.message,
              'message',
              contains('not a valid ZIP'),
            ),
          ),
        );
      } finally {
        if (tempDir.existsSync()) {
          await tempDir.delete(recursive: true);
        }
      }
    });

    testWidgets(
      'Max-length emoji/CJK names render with zero overflow under RTL at 360dp width',
      (WidgetTester tester) async {
        final db = createMemoryDb();
        try {
          await tester.binding.setSurfaceSize(const Size(360, 740));
          addTearDown(() => tester.binding.setSurfaceSize(null));

          const longSpaceName =
              '☀️ Veranda 陽台角落超長名稱空間測試區 with Extra Airflow';
          const longPlantName =
              '🌿 Monstera Variegata アルボ・バリエガータ 🪴 Max-Length Nickname Testing Wrapping & Ellipsis Safety';
          const longSpeciesName =
              'Monstera deliciosa var. borsigiana albo-variegata (verbose cultivar)';

          await tester.runAsync(() async {
            final spaceId = await db.spacesDao.createSpace(
              SpacesCompanion.insert(
                name: longSpaceName,
                lightLevel: LightLevel.brightIndirect,
              ),
            );
            final plantId = await db.plantsDao.createPlantWithDefaultSchedule(
              plant: PlantsCompanion.insert(
                spaceId: spaceId,
                nickname: longPlantName,
                speciesName: longSpeciesName,
                potMaterial: PotMaterial.terracotta,
                potSizeInches: const Value(8.5),
                wateringMethod: WateringMethod.bottomWater,
              ),
              wateringIntervalDays: 7,
              now: fixedMorning,
            );
            await db.careDao.createSchedule(
              CareSchedulesCompanion.insert(
                plantId: plantId,
                taskType: CareTaskType.rotate,
                intervalDays: 14,
                nextDueAt: fixedMorning,
              ),
            );
            await db.propagationsDao.createPropagation(
              PropagationsCompanion.insert(
                name: longPlantName,
                speciesName: const Value(longSpeciesName),
                medium: PropagationMedium.water,
                containerNote: const Value('Amber Glass Apothecary Bottle 🏺'),
                stage: const Value(PropagationStage.rooting),
                startedAt: Value(fixedMorning.subtract(const Duration(days: 9))),
                waterRefreshIntervalDays: const Value(5),
                nextWaterRefreshAt: Value(fixedMorning),
              ),
            );
          });

          Widget wrapRtl(Widget child) {
            return ProviderScope(
              overrides: [
                appDatabaseProvider.overrideWithValue(db),
                todayClockProvider.overrideWithValue(() => fixedMorning),
              ],
              child: MaterialApp(
                theme: LeafiaTheme.light(),
                home: Directionality(
                  textDirection: TextDirection.rtl,
                  child: Scaffold(body: child),
                ),
              ),
            );
          }

          await tester.pumpWidget(wrapRtl(const TodayScreen()));
          await flushDb(tester);
          expect(tester.takeException(), isNull);

          await tester.pumpWidget(wrapRtl(const MyPlantsScreen()));
          await flushDb(tester);
          expect(tester.takeException(), isNull);

          await tester.pumpWidget(wrapRtl(const PropagateScreen()));
          await flushDb(tester);
          expect(tester.takeException(), isNull);

          // Narrow width GrowthTimelineSliderSheet never throws clamp ArgumentError.
          await tester.pumpWidget(
            wrapRtl(
              GrowthTimelineSliderSheet(
                plantName: longPlantName,
                photos: [
                  GrowthPhoto(
                    id: 1,
                    plantId: 1,
                    filePath: '/nonexistent/a.jpg',
                    takenAt: fixedMorning.subtract(const Duration(days: 10)),
                    note: 'Before leaf unfurl',
                  ),
                  GrowthPhoto(
                    id: 2,
                    plantId: 1,
                    filePath: '/nonexistent/b.jpg',
                    takenAt: fixedMorning,
                    note: 'After leaf unfurl',
                  ),
                ],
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

    testWidgets(
      'Rapid double-tap on Log Zone executes once without creating duplicate logs',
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

          final logZoneFinder = find.text('Log Zone');
          expect(logZoneFinder, findsOneWidget);
          await tester.tap(logZoneFinder);
          await tester.tap(logZoneFinder, warnIfMissed: false);
          await flushDb(tester);

          // DemoSeed had 2 completed + 3 due -> exact total 5 (no duplicate logs).
          expect(find.text('5 of 5 tasks done'), findsOneWidget);
        } finally {
          await teardownApp(tester, db);
        }
      },
    );
  });

  group('Polish: Shared LeafiaCircleIconButton & constrained tablet modals', () {
    test('Light and dark themes constrain bottom sheets to 600dp and set floating SnackBar insetPadding', () {
      final light = LeafiaTheme.light();
      final dark = LeafiaTheme.dark();

      expect(light.bottomSheetTheme.constraints?.maxWidth, 600);
      expect(dark.bottomSheetTheme.constraints?.maxWidth, 600);
      expect(light.snackBarTheme.insetPadding, isNotNull);
      expect(dark.snackBarTheme.insetPadding, isNotNull);
    });

    testWidgets(
      'LeafiaCircleIconButton enforces >=48dp touch target and responds to taps',
      (WidgetTester tester) async {
        var tapped = 0;

        await tester.pumpWidget(
          MaterialApp(
            theme: LeafiaTheme.dark(),
            home: Scaffold(
              body: Center(
                child: LeafiaCircleIconButton(
                  key: const ValueKey('polish-circle-btn'),
                  icon: Icons.settings_outlined,
                  label: 'Settings',
                  isActive: true,
                  onTap: () => tapped++,
                ),
              ),
            ),
          ),
        );

        final btn = find.byKey(const ValueKey('polish-circle-btn'));
        final size = tester.getSize(btn);
        expect(size.width, greaterThanOrEqualTo(48));
        expect(size.height, greaterThanOrEqualTo(48));

        await tester.tap(btn);
        await tester.pumpAndSettle();
        expect(tapped, 1);
      },
    );
  });
}
