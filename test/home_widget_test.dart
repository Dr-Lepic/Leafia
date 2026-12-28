import 'dart:io';

import 'package:drift/drift.dart' hide Column, isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leafia/core/services/adaptive_watering_scheduler.dart';
import 'package:leafia/core/services/home_widget_service.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/db/daos/care_dao.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:leafia/data/providers/database_providers.dart';
import 'package:leafia/data/providers/settings_providers.dart';
import 'package:leafia/data/seed/demo_seed.dart';
import 'package:leafia/main.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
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

  group('HomeWidgetSnapshot formatting', () {
    DueCareTask makeTask({
      required String nickname,
      required CareTaskType taskType,
      required DateTime nextDueAt,
    }) {
      return DueCareTask(
        schedule: CareSchedule(
          id: 1,
          plantId: 1,
          taskType: taskType,
          intervalDays: 7,
          nextDueAt: nextDueAt,
          adaptiveEnabled: true,
          snoozeCountCurrentCycle: 0,
          consecutiveSnoozeCycles: 0,
          isActive: true,
        ),
        plant: Plant(
          id: 1,
          spaceId: 1,
          nickname: nickname,
          speciesName: 'Monstera adansonii',
          potMaterial: PotMaterial.terracotta,
          hasDrainage: true,
          wateringMethod: WateringMethod.topWater,
          mistingSensitive: false,
          status: PlantStatus.thriving,
          createdAt: fixedMorning,
        ),
        space: Space(
          id: 1,
          name: 'Shaded Veranda',
          lightLevel: LightLevel.brightIndirect,
          airflowNote: '',
          sortOrder: 0,
          createdAt: fixedMorning,
        ),
      );
    }

    test('formats due, overdue, all-caught-up, and empty conservatory snapshots', () {
      final overdue = HomeWidgetSnapshot.fromTodayQueue(
        dueTasks: [
          makeTask(
            nickname: 'Monstera Adansonii',
            taskType: CareTaskType.water,
            nextDueAt: DateTime(2026, 12, 9),
          ),
          makeTask(
            nickname: 'Fiddle Leaf',
            taskType: CareTaskType.rotate,
            nextDueAt: DateTime(2026, 12, 10),
          ),
        ],
        completedTodayCount: 1,
        now: fixedMorning,
      );
      expect(overdue.dueCount, 2);
      expect(overdue.overdueCount, 1);
      expect(overdue.badgeLabel, '1 overdue');
      expect(overdue.headline, '2 plants need care');
      expect(overdue.subtitle, 'Next: Monstera Adansonii · Water');
      expect(overdue.progressLabel, '1 of 3 tasks done');

      final allDone = HomeWidgetSnapshot.fromTodayQueue(
        dueTasks: const [],
        completedTodayCount: 4,
        now: fixedMorning,
      );
      expect(allDone.badgeLabel, 'All done');
      expect(allDone.headline, 'All caught up!');
      expect(allDone.progressLabel, '4 of 4 tasks done');

      final quiet = HomeWidgetSnapshot.fromTodayQueue(
        dueTasks: const [],
        completedTodayCount: 0,
        now: fixedMorning,
      );
      expect(quiet.badgeLabel, '0 due');
      expect(quiet.headline, 'Your conservatory is quiet');
    });

    test('formats Propagation, Spotlight Plant, and Daylight snapshots accurately', () {
      final propEmpty = PropagationWidgetSnapshot.fromCuttings(
        activeCuttings: const [],
        now: fixedMorning,
      );
      expect(propEmpty.badgeLabel, '0 active');
      expect(propEmpty.headline, 'No active cuttings yet');

      final propActive = PropagationWidgetSnapshot.fromCuttings(
        activeCuttings: [
          Propagation(
            id: 1,
            name: 'Monstera Node',
            medium: PropagationMedium.water,
            stage: PropagationStage.rooting,
            startedAt: DateTime(2026, 12, 1),
            waterRefreshIntervalDays: 5,
            nextWaterRefreshAt: DateTime(2026, 12, 9),
          ),
          Propagation(
            id: 2,
            name: 'Spider Runner',
            medium: PropagationMedium.sphagnumMoss,
            stage: PropagationStage.rooted,
            startedAt: DateTime(2026, 11, 15),
          ),
        ],
        now: fixedMorning,
      );
      expect(propActive.activeCount, 2);
      expect(propActive.waterRefreshDueCount, 1);
      expect(propActive.rootedCount, 1);
      expect(propActive.badgeLabel, '1 refresh due');
      expect(propActive.subtitle, 'Refresh water: Monstera Node');

      final spotlightDue = SpotlightPlantWidgetSnapshot.fromCollection(
        dueTasks: [
          makeTask(
            nickname: 'Calathea Makoyana',
            taskType: CareTaskType.water,
            nextDueAt: DateTime(2026, 12, 10),
          ),
        ],
        plants: const [],
        now: fixedMorning,
      );
      expect(spotlightDue.plantName, 'Calathea Makoyana');
      expect(spotlightDue.countdownLabel, 'Due today · Water');
      expect(spotlightDue.route, '/plants/1');

      final daylight = DaylightWidgetSnapshot.fromContext(
        weather: TodayWeatherContext(
          temperatureC: 24,
          humidityPercent: 68,
          sunrise: DateTime(2026, 12, 10, 6, 15),
          sunset: DateTime(2026, 12, 10, 17, 45),
        ),
        rhythm: SeasonalRhythm.monsoonWinter,
      );
      expect(daylight.daylightWindow, '06:15 – 17:45 Daylight');
      expect(daylight.weatherLine, '24°C · 68% humidity');
      expect(daylight.rhythmLabel, 'Monsoon–Winter');
    });
  });

  group('HomeWidgetService MethodChannel bridge', () {
    test('sends updateDueTodayWidget payload and consumes pending widget route', () async {
      const channel = MethodChannel(HomeWidgetService.channelName);
      final calls = <MethodCall>[];

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            calls.add(call);
            if (call.method == HomeWidgetService.updateMethod) return true;
            if (call.method == HomeWidgetService.consumeRouteMethod) {
              return '/today';
            }
            return null;
          });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null);
      });

      final service = HomeWidgetService(
        channel: channel,
        forceSupportedForTest: true,
      );
      final snapshot = HomeWidgetSnapshot.fromTodayQueue(
        dueTasks: const [],
        completedTodayCount: 2,
        now: fixedMorning,
      );

      final updated = await service.syncDueTodayWidget(snapshot);
      final route = await service.consumePendingWidgetRoute();

      expect(updated, isTrue);
      expect(route, '/today');
      expect(calls.length, 2);
      expect(calls.first.method, HomeWidgetService.updateMethod);
      expect(
        (calls.first.arguments as Map)['headline'],
        'All caught up!',
      );
    });

    test('gracefully no-ops when platform is unsupported', () async {
      final service = HomeWidgetService(forceSupportedForTest: false);
      final updated = await service.syncDueTodayWidget(
        HomeWidgetSnapshot.fromTodayQueue(
          dueTasks: const [],
          completedTodayCount: 0,
          now: fixedMorning,
        ),
      );
      expect(updated, isFalse);
      expect(await service.consumePendingWidgetRoute(), isNull);
    });
  });

  group('LeafiaApp auto-sync & Android AppWidget manifest assets', () {
    testWidgets('LeafiaApp syncs Due Today widget snapshot when queue updates', (
      WidgetTester tester,
    ) async {
      final db = createMemoryDb();
      final synced = <HomeWidgetBundleSnapshot>[];
      final fakeService = _RecordingHomeWidgetService(synced);

      try {
        await tester.runAsync(
          () => DemoSeed.seedSampleData(db, now: fixedMorning),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              todayClockProvider.overrideWithValue(() => fixedMorning),
              homeWidgetServiceProvider.overrideWithValue(fakeService),
            ],
            child: const LeafiaApp(),
          ),
        );
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 60)),
        );
        await tester.pumpAndSettle();

        expect(synced, isNotEmpty);
        final latest = synced.last;
        expect(latest.dueToday.dueCount, 3);
        expect(latest.dueToday.completedTodayCount, 2);
        expect(latest.dueToday.totalTodayCount, 5);
        expect(latest.dueToday.headline, '3 plants need care');
        expect(latest.propagation.activeCount, greaterThan(0));
        expect(latest.spotlight.plantId, isNotNull);
        expect(latest.daylight.daylightWindow, contains('Daylight'));
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        await tester.runAsync(() => db.close());
      }
    });

    test('Android manifest, Kotlin providers, and light/dark XML assets exist for all 6 widgets', () {
      final manifest = File(
        'android/app/src/main/AndroidManifest.xml',
      ).readAsStringSync();
      for (final receiver in const [
        'LeafiaDueTodayWidgetProvider',
        'LeafiaPropagationWidgetProvider',
        'LeafiaSpotlightPlantWidgetProvider',
        'LeafiaCompactDueWidgetProvider',
        'LeafiaQuickToolsWidgetProvider',
        'LeafiaDaylightWidgetProvider',
      ]) {
        expect(manifest, contains(receiver), reason: 'Missing $receiver');
      }

      for (final path in const [
        'android/app/src/main/kotlin/com/leafia/leafia/LeafiaDueTodayWidgetProvider.kt',
        'android/app/src/main/kotlin/com/leafia/leafia/LeafiaAdditionalWidgetProviders.kt',
        'android/app/src/main/res/layout/widget_due_today.xml',
        'android/app/src/main/res/layout/widget_propagation_pulse.xml',
        'android/app/src/main/res/layout/widget_spotlight_plant.xml',
        'android/app/src/main/res/layout/widget_compact_due.xml',
        'android/app/src/main/res/layout/widget_quick_tools.xml',
        'android/app/src/main/res/layout/widget_daylight_strip.xml',
        'android/app/src/main/res/xml/leafia_due_today_widget_info.xml',
        'android/app/src/main/res/xml/leafia_propagation_widget_info.xml',
        'android/app/src/main/res/xml/leafia_spotlight_widget_info.xml',
        'android/app/src/main/res/xml/leafia_compact_due_widget_info.xml',
        'android/app/src/main/res/xml/leafia_quick_tools_widget_info.xml',
        'android/app/src/main/res/xml/leafia_daylight_widget_info.xml',
        'android/app/src/main/res/values/widget_colors.xml',
        'android/app/src/main/res/values-night/widget_colors.xml',
        'android/app/src/main/res/drawable/widget_due_today_bg.xml',
        'android/app/src/main/res/drawable/widget_due_today_badge_bg.xml',
        'android/app/src/main/res/drawable/widget_sage_badge_bg.xml',
        'android/app/src/main/res/drawable/widget_tool_pill_bg.xml',
      ]) {
        expect(File(path).existsSync(), isTrue, reason: 'Missing $path');
      }
    });
  });
}

class _RecordingHomeWidgetService extends HomeWidgetService {
  _RecordingHomeWidgetService(this.recorded)
    : super(forceSupportedForTest: true);

  final List<HomeWidgetBundleSnapshot> recorded;

  @override
  Future<bool> syncAllHomeWidgets(HomeWidgetBundleSnapshot bundle) async {
    recorded.add(bundle);
    return true;
  }

  @override
  Future<String?> consumePendingWidgetRoute() async => null;
}
