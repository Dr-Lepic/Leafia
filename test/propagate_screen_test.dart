import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/core/services/adaptive_watering_scheduler.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:leafia/data/providers/database_providers.dart';
import 'package:leafia/data/seed/demo_seed.dart';
import 'package:leafia/features/plants/widgets/add_edit_plant_sheet.dart';
import 'package:leafia/features/propagate/propagate_screen.dart';
import 'package:leafia/features/propagate/widgets/add_edit_cutting_sheet.dart';
import 'package:leafia/features/propagate/widgets/cutting_card.dart';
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

  Widget buildPropagateTestApp(AppDatabase db, {double textScale = 1.0}) {
    return ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        todayClockProvider.overrideWithValue(() => fixedNow),
      ],
      child: MaterialApp(
        theme: LeafiaTheme.light(),
        builder: (context, child) {
          return MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(textScale),
            ),
            child: child!,
          );
        },
        home: const Scaffold(
          backgroundColor: LeafiaColors.creamCanvas,
          body: PropagateScreen(),
        ),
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

  group('Propagation Station Milestone 4 widget tests', () {
    testWidgets(
      'renders demo seeded cuttings, active counts, day counters, and filter pills',
      timeout: const Timeout(Duration(seconds: 15)),
      (WidgetTester tester) async {
        final db = createMemoryDb();
        try {
          await tester.runAsync(
            () => DemoSeed.seedSampleData(db, now: fixedNow),
          );

          await tester.pumpWidget(buildPropagateTestApp(db));
          await flushDb(tester);

          expect(find.text('Propagation Station'), findsOneWidget);
          expect(find.text('3 Active'), findsOneWidget);
          expect(find.text('New Cutting'), findsOneWidget);

          // Filter pills with tabular counts.
          expect(find.text('All'), findsOneWidget);
          expect(find.text('In Water (2)'), findsOneWidget);
          expect(find.text('In Moss/Perlite (1)'), findsOneWidget);
          expect(find.text('Rooted (1)'), findsOneWidget);

          // Active cards & day counters (14d, 22d, 31d from DemoSeed).
          expect(find.text('Golden Pothos Cutting'), findsOneWidget);
          expect(find.text('Day 14'), findsOneWidget);
          expect(find.text('Glass Tube • Water'), findsOneWidget);

          await tester.scrollUntilVisible(
            find.text('Monstera Node'),
            300,
            scrollable: find.byType(Scrollable).first,
          );
          expect(find.text('Monstera Node'), findsOneWidget);
          expect(find.text('Day 22'), findsOneWidget);
          expect(find.text('Prop Box • Sphagnum Moss'), findsOneWidget);

          await tester.scrollUntilVisible(
            find.text('Spider Plant Baby'),
            300,
            scrollable: find.byType(Scrollable).first,
          );
          expect(find.text('Spider Plant Baby'), findsOneWidget);
          expect(find.text('Day 31'), findsOneWidget);
          expect(find.text('Ready to Pot'), findsOneWidget);

          // Scroll back to top so filter bar is visible.
          await tester.drag(
            find.byType(CustomScrollView),
            const Offset(0, 800),
          );
          await tester.pumpAndSettle();

          // Filter: In Water -> Golden Pothos Cutting & Spider Plant Baby (2).
          await tester.tap(find.byKey(const ValueKey('filter-pill-inWater')));
          await tester.pumpAndSettle();
          expect(find.byType(CuttingCard), findsNWidgets(2));
          expect(find.text('Golden Pothos Cutting'), findsOneWidget);
          expect(find.text('Monstera Node'), findsNothing);

          // Filter: In Moss/Perlite -> Monstera Node (1).
          await tester.tap(
            find.byKey(const ValueKey('filter-pill-inMossOrPerlite')),
          );
          await tester.pumpAndSettle();
          expect(find.byType(CuttingCard), findsOneWidget);
          expect(find.text('Monstera Node'), findsOneWidget);
          expect(find.text('Golden Pothos Cutting'), findsNothing);

          // Filter: Rooted -> Spider Plant Baby (1).
          await tester.tap(find.byKey(const ValueKey('filter-pill-rooted')));
          await tester.pumpAndSettle();
          expect(find.byType(CuttingCard), findsOneWidget);
          expect(find.text('Spider Plant Baby'), findsOneWidget);

          // Back to All -> 3 cards.
          await tester.tap(find.byKey(const ValueKey('filter-pill-all')));
          await tester.pumpAndSettle();
          expect(find.text('3 Active'), findsOneWidget);
        } finally {
          await teardownApp(tester, db);
        }
      },
    );

    testWidgets(
      'creating a new cutting via New Cutting sheet persists to Drift and displays in list',
      timeout: const Timeout(Duration(seconds: 15)),
      (WidgetTester tester) async {
        final db = createMemoryDb();
        try {
          await tester.pumpWidget(buildPropagateTestApp(db));
          await flushDb(tester);

          // Empty state renders when no active cuttings exist.
          expect(find.text('0 Active'), findsOneWidget);
          expect(find.text('No active cuttings yet'), findsOneWidget);
          expect(find.text('Start a Cutting'), findsOneWidget);

          // Open New Cutting sheet via header button.
          await tester.tap(find.byKey(const ValueKey('new-cutting-button')));
          await tester.pumpAndSettle();

          expect(find.text('New Cutting'), findsWidgets);

          await tester.enterText(
            find.byKey(const ValueKey('cutting-name-field')),
            'Philodendron Brasil Node',
          );
          await tester.enterText(
            find.byKey(const ValueKey('cutting-species-field')),
            'Philodendron hederaceum',
          );

          final cuttingSheetScrollable = find
              .descendant(
                of: find.byType(AddEditCuttingSheet),
                matching: find.byType(Scrollable),
              )
              .first;

          // Scroll inside the bottom sheet to fill container & notes.
          await tester.scrollUntilVisible(
            find.byKey(const ValueKey('cutting-container-field')),
            250,
            scrollable: cuttingSheetScrollable,
          );
          await tester.enterText(
            find.byKey(const ValueKey('cutting-container-field')),
            'Amber Jar',
          );

          // Default water refresh interval is 5 days.
          expect(find.text('Refresh every 5 days'), findsOneWidget);

          await tester.scrollUntilVisible(
            find.byKey(const ValueKey('cutting-notes-field')),
            250,
            scrollable: cuttingSheetScrollable,
          );
          await tester.enterText(
            find.byKey(const ValueKey('cutting-notes-field')),
            'Freshly dipped in rooting powder.',
          );

          await tester.tap(find.byKey(const ValueKey('save-cutting-button')));
          await flushDb(tester);

          // Verify rendered in list with Day 1 minimum and 1 Active badge.
          expect(find.text('1 Active'), findsOneWidget);
          expect(find.text('Philodendron Brasil Node'), findsOneWidget);
          expect(find.text('Day 1'), findsOneWidget);
          expect(find.text('Amber Jar • Water'), findsOneWidget);
          expect(find.text('Refresh in 5d'), findsOneWidget);

          // Verify persisted in Drift database.
          final saved = await tester.runAsync(
            () => db.select(db.propagations).get(),
          );
          expect(saved, hasLength(1));
          expect(saved!.first.name, 'Philodendron Brasil Node');
          expect(saved.first.speciesName, 'Philodendron hederaceum');
          expect(saved.first.medium, PropagationMedium.water);
          expect(saved.first.containerNote, 'Amber Jar');
          expect(saved.first.waterRefreshIntervalDays, 5);
          expect(
            saved.first.nextWaterRefreshAt,
            AdaptiveWateringScheduler.dateOnly(
              fixedNow,
            ).add(const Duration(days: 5)),
          );
        } finally {
          await teardownApp(tester, db);
        }
      },
    );

    testWidgets(
      'Refresh Water (Due) updates nextWaterRefreshAt and clears due state',
      timeout: const Timeout(Duration(seconds: 15)),
      (WidgetTester tester) async {
        final db = createMemoryDb();
        try {
          final cuttingId = await tester.runAsync(
            () => db.propagationsDao.createPropagation(
              PropagationsCompanion.insert(
                name: 'Golden Pothos Cutting',
                speciesName: const Value('Epipremnum aureum'),
                medium: PropagationMedium.water,
                containerNote: const Value('Glass Tube'),
                stage: const Value(PropagationStage.rooting),
                startedAt: Value(fixedNow.subtract(const Duration(days: 14))),
                waterRefreshIntervalDays: const Value(5),
                nextWaterRefreshAt: Value(
                  AdaptiveWateringScheduler.dateOnly(fixedNow),
                ),
              ),
            ),
          );

          await tester.pumpWidget(buildPropagateTestApp(db));
          await flushDb(tester);

          final refreshBtn = find.byKey(ValueKey('refresh-water-$cuttingId'));
          expect(refreshBtn, findsOneWidget);
          expect(find.text('Refresh Water (Due)'), findsOneWidget);

          await tester.tap(refreshBtn);
          await flushDb(tester);

          // Due button disappears and countdown appears.
          expect(find.text('Refresh Water (Due)'), findsNothing);
          expect(find.text('Refresh in 5d'), findsOneWidget);
          expect(
            find.text('Refreshed water for Golden Pothos Cutting'),
            findsOneWidget,
          );

          // Verify DB updated.
          final updated = await tester.runAsync(
            () => (db.select(
              db.propagations,
            )..where((t) => t.id.equals(cuttingId!))).getSingle(),
          );
          expect(
            updated!.nextWaterRefreshAt,
            AdaptiveWateringScheduler.dateOnly(
              fixedNow,
            ).add(const Duration(days: 5)),
          );
        } finally {
          await teardownApp(tester, db);
        }
      },
    );

    testWidgets(
      'tapping stepper advances stage to Rooted and reveals Move to My Plants',
      timeout: const Timeout(Duration(seconds: 15)),
      (WidgetTester tester) async {
        final db = createMemoryDb();
        try {
          final cuttingId = await tester.runAsync(
            () => db.propagationsDao.createPropagation(
              PropagationsCompanion.insert(
                name: 'Monstera Node',
                speciesName: const Value('Monstera adansonii'),
                medium: PropagationMedium.sphagnumMoss,
                containerNote: const Value('Prop Box'),
                stage: const Value(PropagationStage.rooting),
                startedAt: Value(fixedNow.subtract(const Duration(days: 20))),
              ),
            ),
          );

          await tester.pumpWidget(buildPropagateTestApp(db));
          await flushDb(tester);

          expect(find.text('Move to My Plants'), findsNothing);
          expect(find.text('Ready to Pot'), findsNothing);
          expect(find.text('Rooted (0)'), findsOneWidget);

          // Tap the Rooted node on the 4-step stepper.
          await tester.tap(
            find.byKey(ValueKey('cutting-$cuttingId-stage-rooted')),
          );
          await flushDb(tester);

          expect(find.text('Ready to Pot'), findsOneWidget);
          expect(find.text('Move to My Plants'), findsOneWidget);
          expect(find.text('Rooted (1)'), findsOneWidget);

          final updated = await tester.runAsync(
            () => (db.select(
              db.propagations,
            )..where((t) => t.id.equals(cuttingId!))).getSingle(),
          );
          expect(updated!.stage, PropagationStage.rooted);
        } finally {
          await teardownApp(tester, db);
        }
      },
    );

    testWidgets(
      'Move to My Plants opens pre-filled AddEditPlantSheet, creates Plant, and marks cutting potted',
      timeout: const Timeout(Duration(seconds: 15)),
      (WidgetTester tester) async {
        final db = createMemoryDb();
        try {
          await tester.runAsync(() async {
            await db.spacesDao.createSpace(
              SpacesCompanion.insert(
                name: 'Bright Window',
                lightLevel: LightLevel.brightIndirect,
              ),
            );
          });
          final cuttingId = await tester.runAsync(
            () => db.propagationsDao.createPropagation(
              PropagationsCompanion.insert(
                name: 'Spider Plant Baby',
                speciesName: const Value('Chlorophytum comosum'),
                medium: PropagationMedium.sphagnumMoss,
                containerNote: const Value('Mini Jar'),
                stage: const Value(PropagationStage.rooted),
                startedAt: Value(fixedNow.subtract(const Duration(days: 31))),
                notes: const Value('Secondary roots > 4cm — ready to pot.'),
              ),
            ),
          );

          await tester.pumpWidget(buildPropagateTestApp(db));
          await flushDb(tester);

          expect(find.text('1 Active'), findsOneWidget);
          final graduateBtn = find.byKey(
            ValueKey('graduate-cutting-$cuttingId'),
          );
          expect(graduateBtn, findsOneWidget);

          await tester.tap(graduateBtn);
          await flushDb(tester);

          // Verify AddEditPlantSheet opened with prefilled fields from cutting.
          expect(find.text('Add Plant'), findsOneWidget);
          final plantSheetScrollable = find
              .descendant(
                of: find.byType(AddEditPlantSheet),
                matching: find.byType(Scrollable),
              )
              .first;
          await tester.scrollUntilVisible(
            find.byKey(const ValueKey('plant-species-field')),
            250,
            scrollable: plantSheetScrollable,
          );
          final nicknameField = tester.widget<TextFormField>(
            find.byKey(const ValueKey('plant-nickname-field')),
          );
          final speciesField = tester.widget<TextFormField>(
            find.byKey(const ValueKey('plant-species-field')),
          );
          expect(nicknameField.controller?.text, 'Spider Plant Baby');
          expect(speciesField.controller?.text, 'Chlorophytum comosum');

          // Save the new plant.
          await tester.tap(find.byKey(const ValueKey('save-plant-button')));
          await flushDb(tester);

          // Celebratory snackbar, cutting moves out of active into graduated.
          expect(
            find.text('Moved Spider Plant Baby to My Plants'),
            findsOneWidget,
          );
          expect(find.text('0 Active'), findsOneWidget);
          expect(find.text('Graduated to My Plants (1)'), findsOneWidget);

          // Expand Graduated section to verify cutting appears there.
          await tester.tap(
            find.byKey(const ValueKey('graduated-section-toggle')),
          );
          await tester.pumpAndSettle();
          expect(find.text('Spider Plant Baby'), findsOneWidget);

          // Verify both Plant creation and PropagationStage.potted in DB.
          final plants = await tester.runAsync(
            () => db.select(db.plants).get(),
          );
          expect(plants, hasLength(1));
          expect(plants!.first.nickname, 'Spider Plant Baby');
          expect(plants.first.speciesName, 'Chlorophytum comosum');
          expect(
            plants.first.notes,
            'Secondary roots > 4cm — ready to pot.',
          );

          final updatedCutting = await tester.runAsync(
            () => (db.select(
              db.propagations,
            )..where((t) => t.id.equals(cuttingId!))).getSingle(),
          );
          expect(updatedCutting!.stage, PropagationStage.potted);
        } finally {
          await teardownApp(tester, db);
        }
      },
    );

    testWidgets(
      'deleting a cutting requires confirmation dialog and removes it from DB',
      timeout: const Timeout(Duration(seconds: 15)),
      (WidgetTester tester) async {
        final db = createMemoryDb();
        try {
          final cuttingId = await tester.runAsync(
            () => db.propagationsDao.createPropagation(
              PropagationsCompanion.insert(
                name: 'ZZ Leaf Cutting',
                speciesName: const Value('Zamioculcas zamiifolia'),
                medium: PropagationMedium.perlite,
                stage: const Value(PropagationStage.cutting),
                startedAt: Value(fixedNow.subtract(const Duration(days: 8))),
              ),
            ),
          );

          await tester.pumpWidget(buildPropagateTestApp(db));
          await flushDb(tester);

          expect(find.text('ZZ Leaf Cutting'), findsOneWidget);

          // Open Edit Cutting sheet.
          await tester.tap(find.byKey(ValueKey('edit-cutting-$cuttingId')));
          await tester.pumpAndSettle();
          expect(find.text('Edit Cutting'), findsOneWidget);

          // Scroll to Delete Cutting button inside the sheet.
          final editSheetScrollable = find
              .descendant(
                of: find.byType(AddEditCuttingSheet),
                matching: find.byType(Scrollable),
              )
              .first;
          await tester.scrollUntilVisible(
            find.byKey(const ValueKey('delete-cutting-button')),
            300,
            scrollable: editSheetScrollable,
          );

          // Tap Delete Cutting -> confirmation dialog appears.
          await tester.tap(find.byKey(const ValueKey('delete-cutting-button')));
          await tester.pumpAndSettle();
          expect(find.text('Delete Cutting?'), findsOneWidget);

          // Cancel keeps the cutting intact.
          await tester.tap(find.text('Cancel'));
          await tester.pumpAndSettle();
          expect(find.text('Edit Cutting'), findsOneWidget);

          final stillExists = await tester.runAsync(
            () => db.select(db.propagations).get(),
          );
          expect(stillExists, hasLength(1));

          // Tap Delete Cutting again and confirm.
          await tester.tap(find.byKey(const ValueKey('delete-cutting-button')));
          await tester.pumpAndSettle();
          await tester.tap(
            find.byKey(const ValueKey('confirm-delete-cutting-button')),
          );
          await flushDb(tester);

          expect(find.text('ZZ Leaf Cutting'), findsNothing);
          expect(find.text('0 Active'), findsOneWidget);

          final remaining = await tester.runAsync(
            () => db.select(db.propagations).get(),
          );
          expect(remaining, isEmpty);
        } finally {
          await teardownApp(tester, db);
        }
      },
    );

    testWidgets(
      'renders cleanly without overflow on narrow screens and large text scale',
      timeout: const Timeout(Duration(seconds: 15)),
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final db = createMemoryDb();
        try {
          await tester.runAsync(
            () => DemoSeed.seedSampleData(db, now: fixedNow),
          );

          await tester.pumpWidget(buildPropagateTestApp(db, textScale: 1.3));
          await flushDb(tester);

          expect(tester.takeException(), isNull);
          expect(find.text('Propagation Station'), findsOneWidget);
          expect(find.text('Golden Pothos Cutting'), findsOneWidget);
        } finally {
          await teardownApp(tester, db);
        }
      },
    );
  });
}
