import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:leafia/data/providers/database_providers.dart';
import 'package:leafia/data/seed/demo_seed.dart';
import 'package:leafia/features/today/widgets/today_header.dart';
import 'package:leafia/main.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final fixedMorning = DateTime(2026, 12, 10, 9, 30);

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

  group('TodayHeader greeting & metadata helpers', () {
    test('returns dynamic greeting by hour', () {
      expect(greetingForHour(8), 'Good Morning');
      expect(greetingForHour(14), 'Good Afternoon');
      expect(greetingForHour(20), 'Good Evening');
      expect(greetingForHour(2), 'Good Evening');
    });
  });

  group('Today Dashboard Milestone 2 integration', () {
    testWidgets(
      'empty garden loads sample data, filters by space, and runs batch Log Zone with Undo',
      timeout: const Timeout(Duration(seconds: 15)),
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

          expect(find.text('Load Sample Garden'), findsOneWidget);
          await tester.tap(find.text('Load Sample Garden'));
          await flushDb(tester);

          // Seeded Stitch data: 2 completed, 3 due in Shaded Veranda
          expect(find.text('2 of 5 tasks done'), findsOneWidget);
          expect(
            find.text('3 plants in Shaded Veranda need care'),
            findsOneWidget,
          );
          expect(find.text('Monstera Adansonii'), findsOneWidget);
          expect(find.text('Hold to Water'), findsOneWidget);
          expect(find.text('Still Damp'), findsOneWidget);
          expect(find.text('Mark Rotated'), findsOneWidget);

          // Filter to Living Room (0 due tasks there) -> hides batch banner & cards
          await tester.tap(find.text('Living Room'));
          await flushDb(tester);
          expect(
            find.text('3 plants in Shaded Veranda need care'),
            findsNothing,
          );
          expect(find.text('All caught up in this space'), findsOneWidget);

          // Back to All Spaces -> tap Log Zone -> all 3 tasks logged, Undo restores them
          await tester.tap(find.text('All Spaces'));
          await flushDb(tester);
          await tester.tap(find.text('Log Zone'));
          await flushDb(tester);

          expect(find.text('5 of 5 tasks done'), findsOneWidget);
          expect(find.text('All caught up for today!'), findsOneWidget);
          final snackBarUndo = find.descendant(
            of: find.byType(SnackBar),
            matching: find.text('Undo'),
          );
          expect(snackBarUndo, findsOneWidget);

          await tester.tap(snackBarUndo);
          await flushDb(tester);

          expect(find.text('2 of 5 tasks done'), findsOneWidget);
          expect(find.text('Monstera Adansonii'), findsOneWidget);
        } finally {
          await teardownApp(tester, db);
        }
      },
    );

    testWidgets(
      'Hold to Water completes task, Still Damp snoozes, and Completed Today accordion supports Undo',
      timeout: const Timeout(Duration(seconds: 15)),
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

          // Hold to Water on Monstera Adansonii (~850ms)
          final holdGesture = await tester.startGesture(
            tester.getCenter(find.text('Hold to Water')),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 900));
          await holdGesture.up();
          await flushDb(tester);

          expect(find.text('3 of 5 tasks done'), findsOneWidget);

          // Scroll to Completed Today (3), expand, ensure Undo visible, and tap Undo
          final accordionFinder = find.text('Completed Today (3)');
          await tester.scrollUntilVisible(
            accordionFinder,
            250,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          expect(accordionFinder, findsOneWidget);

          await tester.tap(accordionFinder);
          await tester.pumpAndSettle();

          final undoButtons = find.text('Undo');
          await tester.ensureVisible(undoButtons.first);
          await tester.pumpAndSettle();
          await tester.tap(undoButtons.first);
          await flushDb(tester);

          expect(find.text('Completed Today (2)'), findsOneWidget);

          // Scroll back up to top & verify count + Still Damp snooze
          await tester.scrollUntilVisible(
            find.text('2 of 5 tasks done'),
            -250,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          expect(find.text('2 of 5 tasks done'), findsOneWidget);

          final stillDampFinder = find.text('Still Damp');
          await tester.ensureVisible(stillDampFinder);
          await tester.pumpAndSettle();
          await tester.tap(stillDampFinder);
          await flushDb(tester);

          expect(
            find.textContaining('snoozed for 2 days'),
            findsOneWidget,
          );
          await tester.scrollUntilVisible(
            find.text('2 of 4 tasks done'),
            -250,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          expect(find.text('2 of 4 tasks done'), findsOneWidget);
        } finally {
          await teardownApp(tester, db);
        }
      },
    );

    testWidgets(
      'adaptive Still Damp prompt appears after 2nd snoozed cycle and Update extends interval',
      timeout: const Timeout(Duration(seconds: 15)),
      (WidgetTester tester) async {
        final db = createMemoryDb();
        try {
          final plantId = (await tester.runAsync(() async {
            final spaceId = await db.spacesDao.createSpace(
              SpacesCompanion.insert(
                name: 'Veranda',
                lightLevel: LightLevel.brightIndirect,
              ),
            );
            final pId = await db.plantsDao.createPlant(
              PlantsCompanion.insert(
                spaceId: spaceId,
                nickname: 'Fiddle Leaf',
                speciesName: 'Ficus lyrata',
                potMaterial: PotMaterial.terracotta,
                potSizeInches: const Value(8.0),
                wateringMethod: WateringMethod.topWater,
              ),
            );
            // Already had 1 snoozed cycle and 1 Still Damp in the current cycle.
            await db.careDao.createSchedule(
              CareSchedulesCompanion.insert(
                plantId: pId,
                taskType: CareTaskType.water,
                intervalDays: 5,
                nextDueAt: DateTime(2026, 12, 10),
                snoozeCountCurrentCycle: const Value(1),
                consecutiveSnoozeCycles: const Value(1),
              ),
            );
            return pId;
          }))!;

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

          // Hold to Water completes the 2nd snoozed cycle -> triggers adaptive prompt.
          final gesture = await tester.startGesture(
            tester.getCenter(find.text('Hold to Water')),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 900));
          await gesture.up();
          await flushDb(tester);

          expect(
            find.textContaining(
              "Still damp often — extend Fiddle Leaf's watering interval from 5 to 6 days?",
            ),
            findsOneWidget,
          );

          await tester.tap(find.text('Update'));
          await flushDb(tester);

          final updated = (await tester.runAsync(
            () => (db.select(db.careSchedules)
                  ..where((t) => t.plantId.equals(plantId)))
                .getSingle(),
          ))!;
          expect(updated.intervalDays, 6);
          expect(updated.consecutiveSnoozeCycles, 0);
        } finally {
          await teardownApp(tester, db);
        }
      },
    );
  });
}
