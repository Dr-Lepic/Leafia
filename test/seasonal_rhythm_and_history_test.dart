import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leafia/app/router.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/core/services/adaptive_watering_scheduler.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:leafia/data/providers/database_providers.dart';
import 'package:leafia/features/plant_passport/widgets/care_history_timeline_card.dart';
import 'package:leafia/main.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final fixedNow = DateTime(2026, 12, 28, 9, 30);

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

  Future<int> seedPlant(AppDatabase db, {String nickname = 'Monstera'}) async {
    final spaceId = await db.spacesDao.createSpace(
      SpacesCompanion.insert(
        name: 'East Veranda',
        lightLevel: LightLevel.brightIndirect,
      ),
    );
    return db.plantsDao.createPlant(
      PlantsCompanion.insert(
        spaceId: spaceId,
        nickname: nickname,
        speciesName: 'Monstera deliciosa',
        potMaterial: PotMaterial.terracotta,
        wateringMethod: WateringMethod.topWater,
      ),
    );
  }

  group('SeasonalRhythm & AdaptiveWateringScheduler seasonal helpers', () {
    test('SeasonalRhythm exposes metadata, factors, and safe fromName parsing', () {
      expect(SeasonalRhythm.summer.displayName, 'Summer');
      expect(SeasonalRhythm.springFall.displayName, 'Spring / Fall');
      expect(SeasonalRhythm.monsoonWinter.displayName, 'Monsoon / Winter');

      expect(SeasonalRhythm.summer.subtitle, isNotEmpty);
      expect(SeasonalRhythm.springFall.subtitle, isNotEmpty);
      expect(SeasonalRhythm.monsoonWinter.subtitle, isNotEmpty);

      expect(SeasonalRhythm.summer.wateringFactor, lessThan(1.0));
      expect(SeasonalRhythm.springFall.wateringFactor, 1.0);
      expect(SeasonalRhythm.monsoonWinter.wateringFactor, greaterThan(1.0));

      expect(SeasonalRhythm.fromName('summer'), SeasonalRhythm.summer);
      expect(SeasonalRhythm.fromName('springFall'), SeasonalRhythm.springFall);
      expect(
        SeasonalRhythm.fromName('monsoonWinter'),
        SeasonalRhythm.monsoonWinter,
      );
      expect(SeasonalRhythm.fromName(null), SeasonalRhythm.springFall);
      expect(SeasonalRhythm.fromName('unknown'), SeasonalRhythm.springFall);
    });

    test('suggestedIntervalForSeason & nextWateringIntervalWithSeason adjust and clamp cleanly', () {
      // Standard 7-day cadence across seasons
      expect(
        AdaptiveWateringScheduler.suggestedIntervalForSeason(
          7,
          SeasonalRhythm.summer,
        ),
        6,
      );
      expect(
        AdaptiveWateringScheduler.suggestedIntervalForSeason(
          7,
          SeasonalRhythm.springFall,
        ),
        7,
      );
      expect(
        AdaptiveWateringScheduler.suggestedIntervalForSeason(
          7,
          SeasonalRhythm.monsoonWinter,
        ),
        9,
      );

      // Named helper matches suggestedIntervalForSeason
      expect(
        AdaptiveWateringScheduler.nextWateringIntervalWithSeason(
          baseIntervalDays: 10,
          rhythm: SeasonalRhythm.summer,
        ),
        9,
      );
      expect(
        AdaptiveWateringScheduler.nextWateringIntervalWithSeason(
          baseIntervalDays: 10,
          rhythm: SeasonalRhythm.monsoonWinter,
        ),
        13,
      );

      // Clamping boundaries (>= 1 day, <= 90 days)
      expect(
        AdaptiveWateringScheduler.suggestedIntervalForSeason(
          1,
          SeasonalRhythm.summer,
        ),
        1,
      );
      expect(
        AdaptiveWateringScheduler.suggestedIntervalForSeason(
          0,
          SeasonalRhythm.summer,
        ),
        1,
      );
      expect(
        AdaptiveWateringScheduler.suggestedIntervalForSeason(
          -4,
          SeasonalRhythm.springFall,
        ),
        1,
      );
      expect(
        AdaptiveWateringScheduler.suggestedIntervalForSeason(
          85,
          SeasonalRhythm.monsoonWinter,
        ),
        AdaptiveWateringScheduler.maxIntervalDays,
      );
    });

    test('completeTask & resolveIntervalExtension apply seasonalRhythm to watering only', () {
      final baseState = AdaptiveScheduleState(
        taskType: CareTaskType.water,
        intervalDays: 7,
        adaptiveEnabled: true,
        nextDueAt: DateTime(2026, 12, 28),
      );

      final summerResult = AdaptiveWateringScheduler.completeTask(
        baseState,
        fixedNow,
        seasonalRhythm: SeasonalRhythm.summer,
      );
      expect(summerResult.nextState.intervalDays, 7);
      expect(summerResult.nextState.nextDueAt, DateTime(2027, 1, 3)); // +6d

      final winterResult = AdaptiveWateringScheduler.completeTask(
        baseState,
        fixedNow,
        seasonalRhythm: SeasonalRhythm.monsoonWinter,
      );
      expect(winterResult.nextState.intervalDays, 7);
      expect(winterResult.nextState.nextDueAt, DateTime(2027, 1, 6)); // +9d

      // Non-water tasks remain unaffected by watering season multiplier
      final rotateState = AdaptiveScheduleState(
        taskType: CareTaskType.rotate,
        intervalDays: 14,
        adaptiveEnabled: true,
        nextDueAt: DateTime(2026, 12, 28),
      );
      final rotateResult = AdaptiveWateringScheduler.completeTask(
        rotateState,
        fixedNow,
        seasonalRhythm: SeasonalRhythm.monsoonWinter,
      );
      expect(rotateResult.nextState.nextDueAt, DateTime(2027, 1, 11)); // +14d

      // Accepting extension shifts nextDueAt using the active seasonal rhythm
      final snoozed = baseState.copyWith(snoozeCountCurrentCycle: 2);
      final completed = AdaptiveWateringScheduler.completeTask(
        snoozed,
        fixedNow,
        seasonalRhythm: SeasonalRhythm.monsoonWinter,
      );
      expect(completed.shouldSuggestIntervalExtension, isTrue);
      expect(completed.suggestedIntervalDays, 8);

      final accepted = AdaptiveWateringScheduler.resolveIntervalExtension(
        completed.nextState,
        accept: true,
        now: fixedNow,
        seasonalRhythm: SeasonalRhythm.monsoonWinter,
      );
      expect(accepted.intervalDays, 8);
      // 8 * 1.25 = 10 days from 2026-12-28 -> 2027-01-07
      expect(accepted.nextDueAt, DateTime(2027, 1, 7));
    });
  });

  group('CareDao.watchCareLogsForPlant', () {
    test('returns newest-first logs for plantId, supports taskType filter and limit', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      final plantA = await seedPlant(db, nickname: 'Monstera');
      final plantB = await seedPlant(db, nickname: 'Pothos');

      final sameTimestamp = DateTime(2026, 12, 27, 10, 0);
      final idOld = await db.into(db.careLogs).insert(
            CareLogsCompanion.insert(
              plantId: plantA,
              taskType: CareTaskType.water,
              action: CareLogAction.completed,
              loggedAt: Value(DateTime(2026, 12, 25, 8, 0)),
            ),
          );
      final idTieFirst = await db.into(db.careLogs).insert(
            CareLogsCompanion.insert(
              plantId: plantA,
              taskType: CareTaskType.fertilize,
              action: CareLogAction.completed,
              loggedAt: Value(sameTimestamp),
              dilutionUsed: const Value('2ml/L'),
            ),
          );
      final idTieSecond = await db.into(db.careLogs).insert(
            CareLogsCompanion.insert(
              plantId: plantA,
              taskType: CareTaskType.water,
              action: CareLogAction.stillDampSnoozed,
              loggedAt: Value(sameTimestamp),
            ),
          );
      final idNewest = await db.into(db.careLogs).insert(
            CareLogsCompanion.insert(
              plantId: plantA,
              taskType: CareTaskType.treatment,
              action: CareLogAction.completed,
              loggedAt: Value(DateTime(2026, 12, 28, 9, 0)),
              notes: const Value('Neem oil spray'),
            ),
          );
      // Different plant log should not appear in plantA stream.
      await db.into(db.careLogs).insert(
            CareLogsCompanion.insert(
              plantId: plantB,
              taskType: CareTaskType.water,
              action: CareLogAction.completed,
              loggedAt: Value(DateTime(2026, 12, 28, 12, 0)),
            ),
          );

      final allLogs = await db.careDao.watchCareLogsForPlant(plantA).first;
      expect(
        allLogs.map((l) => l.id).toList(),
        [idNewest, idTieSecond, idTieFirst, idOld],
      );

      final waterOnly = await db.careDao
          .watchCareLogsForPlant(plantA, taskType: CareTaskType.water)
          .first;
      expect(waterOnly.map((l) => l.id).toList(), [idTieSecond, idOld]);

      final limited =
          await db.careDao.watchCareLogsForPlant(plantA, limit: 2).first;
      expect(limited.map((l) => l.id).toList(), [idNewest, idTieSecond]);
    });
  });

  group('CareHistoryTimelineCard widget tests', () {
    testWidgets(
      'renders clean empty state when plant has no care logs',
      timeout: const Timeout(Duration(seconds: 15)),
      (WidgetTester tester) async {
        final db = createMemoryDb();
        try {
          final plantId = (await tester.runAsync(() => seedPlant(db)))!;

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                appDatabaseProvider.overrideWithValue(db),
                todayClockProvider.overrideWithValue(() => fixedNow),
              ],
              child: MaterialApp(
                theme: LeafiaTheme.light(),
                home: Scaffold(
                  body: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: CareHistoryTimelineCard(plantId: plantId),
                  ),
                ),
              ),
            ),
          );
          await flushDb(tester);

          expect(
            find.byKey(const ValueKey('care-history-card')),
            findsOneWidget,
          );
          expect(
            find.byKey(const ValueKey('care-history-empty-state')),
            findsOneWidget,
          );
          expect(find.text('Care History'), findsOneWidget);
          expect(find.text('0 entries'), findsOneWidget);
          expect(find.text('No care logs yet'), findsOneWidget);
        } finally {
          await teardownApp(tester, db);
        }
      },
    );

    testWidgets(
      'renders chronological entries with action pills, dilution & notes, and filters by task type and Still Damp',
      timeout: const Timeout(Duration(seconds: 20)),
      (WidgetTester tester) async {
        final db = createMemoryDb();
        try {
          late int plantId;
          late int waterLogId;
          late int dampLogId;
          late int feedLogId;
          late int mistLogId;
          await tester.runAsync(() async {
            plantId = await seedPlant(db);
            waterLogId = await db.into(db.careLogs).insert(
                  CareLogsCompanion.insert(
                    plantId: plantId,
                    taskType: CareTaskType.water,
                    action: CareLogAction.completed,
                    loggedAt: Value(DateTime(2026, 12, 26, 8, 15)),
                    notes: const Value('Bottom soaked 15 min'),
                  ),
                );
            dampLogId = await db.into(db.careLogs).insert(
                  CareLogsCompanion.insert(
                    plantId: plantId,
                    taskType: CareTaskType.water,
                    action: CareLogAction.stillDampSnoozed,
                    loggedAt: Value(DateTime(2026, 12, 27, 9, 0)),
                  ),
                );
            feedLogId = await db.into(db.careLogs).insert(
                  CareLogsCompanion.insert(
                    plantId: plantId,
                    taskType: CareTaskType.fertilize,
                    action: CareLogAction.completed,
                    loggedAt: Value(DateTime(2026, 12, 28, 7, 45)),
                    dilutionUsed: const Value('2ml per 1L'),
                    notes: const Value('Half-strength liquid seaweed'),
                  ),
                );
            mistLogId = await db.into(db.careLogs).insert(
                  CareLogsCompanion.insert(
                    plantId: plantId,
                    taskType: CareTaskType.mist,
                    action: CareLogAction.skipped,
                    loggedAt: Value(DateTime(2026, 12, 28, 9, 20)),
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
                home: Scaffold(
                  body: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: CareHistoryTimelineCard(plantId: plantId),
                  ),
                ),
              ),
            ),
          );
          await flushDb(tester);

          // All 4 entries rendered in newest-first order.
          expect(find.text('4 entries'), findsOneWidget);
          expect(
            find.byKey(ValueKey('care-history-item-$mistLogId')),
            findsOneWidget,
          );
          expect(
            find.byKey(ValueKey('care-history-item-$feedLogId')),
            findsOneWidget,
          );
          expect(
            find.byKey(ValueKey('care-history-item-$dampLogId')),
            findsOneWidget,
          );
          expect(
            find.byKey(ValueKey('care-history-item-$waterLogId')),
            findsOneWidget,
          );

          // Verify chronological order (newest above oldest).
          final mistTop = tester
              .getTopLeft(find.byKey(ValueKey('care-history-item-$mistLogId')))
              .dy;
          final waterTop = tester
              .getTopLeft(find.byKey(ValueKey('care-history-item-$waterLogId')))
              .dy;
          expect(mistTop, lessThan(waterTop));

          // Verify action pills, tabular dates, dilutionUsed, and notes.
          expect(find.text('Completed'), findsNWidgets(2));
          expect(find.text('Skipped'), findsOneWidget);
          expect(find.text('Dilution: 2ml per 1L'), findsOneWidget);
          expect(find.text('Half-strength liquid seaweed'), findsOneWidget);
          expect(find.text('Bottom soaked 15 min'), findsOneWidget);
          expect(find.text('Dec 28, 2026 • 7:45 AM'), findsOneWidget);

          // Dynamic present task type chip (Mist) is exposed alongside common chips.
          expect(
            find.byKey(const ValueKey('care-history-filter-all')),
            findsOneWidget,
          );
          expect(
            find.byKey(const ValueKey('care-history-filter-mist')),
            findsOneWidget,
          );

          // Filter by Fertilize -> only feedLogId shown.
          await tester.tap(
            find.byKey(const ValueKey('care-history-filter-fertilize')),
          );
          await tester.pumpAndSettle();

          expect(find.text('1 of 4'), findsOneWidget);
          expect(
            find.byKey(ValueKey('care-history-item-$feedLogId')),
            findsOneWidget,
          );
          expect(
            find.byKey(ValueKey('care-history-item-$waterLogId')),
            findsNothing,
          );

          // Filter by Still Damp -> only dampLogId shown.
          final stillDampChip = find.byKey(
            const ValueKey('care-history-filter-stillDamp'),
          );
          await tester.ensureVisible(stillDampChip);
          await tester.tap(stillDampChip);
          await tester.pumpAndSettle();

          expect(
            find.byKey(ValueKey('care-history-item-$dampLogId')),
            findsOneWidget,
          );
          expect(
            find.byKey(ValueKey('care-history-item-$waterLogId')),
            findsNothing,
          );

          // Filter by Treatment (0 matches) -> clean filtered empty state + Show All reset.
          final treatmentChip = find.byKey(
            const ValueKey('care-history-filter-treatment'),
          );
          await tester.ensureVisible(treatmentChip);
          await tester.tap(treatmentChip);
          await tester.pumpAndSettle();

          expect(
            find.byKey(const ValueKey('care-history-empty-state')),
            findsOneWidget,
          );
          expect(find.text('No Treatment logs yet'), findsOneWidget);

          await tester.tap(find.text('Show All Logs'));
          await tester.pumpAndSettle();
          expect(find.text('4 entries'), findsOneWidget);
        } finally {
          await teardownApp(tester, db);
        }
      },
    );

    testWidgets(
      'PlantPassportScreen renders CareHistoryTimelineCard below Health & Diagnostics and updates reactively',
      timeout: const Timeout(Duration(seconds: 20)),
      (WidgetTester tester) async {
        final db = createMemoryDb();
        try {
          late int plantId;
          late int logId;
          await tester.runAsync(() async {
            plantId = await seedPlant(db, nickname: 'Alocasia Frydek');
            logId = await db.into(db.careLogs).insert(
                  CareLogsCompanion.insert(
                    plantId: plantId,
                    taskType: CareTaskType.rotate,
                    action: CareLogAction.snoozed,
                    loggedAt: Value(DateTime(2026, 12, 27, 14, 5)),
                    notes: const Value('Waiting for sunny morning'),
                  ),
                );
          });

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                appDatabaseProvider.overrideWithValue(db),
                todayClockProvider.overrideWithValue(() => fixedNow),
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

          final historyCard = find.byKey(const ValueKey('care-history-card'));
          await tester.scrollUntilVisible(
            historyCard,
            260,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();

          expect(historyCard, findsOneWidget);
          expect(
            find.byKey(ValueKey('care-history-item-$logId')),
            findsOneWidget,
          );
          expect(find.text('Snoozed'), findsOneWidget);
          expect(find.text('Waiting for sunny morning'), findsOneWidget);

          // Insert a new care log and verify the timeline updates reactively.
          final newLogId = (await tester.runAsync(
            () => db.careDao.logAdHocCare(
              plantId: plantId,
              taskType: CareTaskType.water,
              now: fixedNow,
              notes: 'Filtered rainwater',
            ),
          ))!;
          await flushDb(tester);

          expect(find.text('2 entries'), findsOneWidget);
          expect(
            find.byKey(ValueKey('care-history-item-$newLogId')),
            findsOneWidget,
          );
          expect(find.text('Filtered rainwater'), findsOneWidget);
        } finally {
          await teardownApp(tester, db);
        }
      },
    );
  });
}
