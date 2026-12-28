import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:leafia/app/router.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/core/services/adaptive_watering_scheduler.dart';
import 'package:leafia/core/services/backup_service.dart';
import 'package:leafia/core/services/notification_service.dart';
import 'package:leafia/core/services/weather_daylight_service.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:leafia/data/providers/database_providers.dart';
import 'package:leafia/data/providers/settings_providers.dart';
import 'package:leafia/main.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

class _ScheduledCall {
  const _ScheduledCall({
    required this.id,
    required this.title,
    required this.body,
    required this.payload,
    required this.androidScheduleMode,
  });

  final int id;
  final String title;
  final String body;
  final String? payload;
  final AndroidScheduleMode androidScheduleMode;
}

class _FakeLocalNotificationsClient implements LocalNotificationsClient {
  int initializeCalls = 0;
  int requestPermissionCalls = 0;
  String? launchPayload;
  void Function(String? payload)? capturedOnNotificationTap;
  final List<_ScheduledCall> scheduled = <_ScheduledCall>[];
  final List<int> cancelledIds = <int>[];

  @override
  Future<bool> initialize({
    void Function(String? payload)? onNotificationTap,
  }) async {
    initializeCalls++;
    capturedOnNotificationTap = onNotificationTap;
    return true;
  }

  @override
  Future<String?> getLaunchNotificationPayload() async => launchPayload;

  @override
  Future<void> configureLocalTimeZone() async {
    if (tz.timeZoneDatabase.locations.isEmpty) {
      tz_data.initializeTimeZones();
    }
    tz.setLocalLocation(tz.UTC);
  }

  @override
  Future<bool> requestPermissionsOnInteraction() async {
    requestPermissionCalls++;
    return true;
  }

  @override
  Future<bool> arePermissionsGranted() async => true;

  @override
  Future<void> zonedSchedule({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime scheduledDate,
    required NotificationDetails notificationDetails,
    required AndroidScheduleMode androidScheduleMode,
    DateTimeComponents? matchDateTimeComponents,
    String? payload,
  }) async {
    scheduled.add(
      _ScheduledCall(
        id: id,
        title: title,
        body: body,
        payload: payload,
        androidScheduleMode: androidScheduleMode,
      ),
    );
  }

  @override
  Future<void> show({
    required int id,
    required String title,
    required String body,
    required NotificationDetails notificationDetails,
    String? payload,
  }) async {}

  @override
  Future<void> cancel(int id) async {
    cancelledIds.add(id);
  }
}

void main() {
  final fixedNow = DateTime(2026, 12, 28, 10, 0);

  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    tz_data.initializeTimeZones();
    tz.setLocalLocation(tz.UTC);
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  AppDatabase createMemoryDb() {
    return AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
  }

  Future<void> flushAsync(WidgetTester tester) async {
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

  group('Milestone 10 Settings ThemeMode, Seasonal Rhythm, Auto-Sync & Deep-Link', () {
    testWidgets(
      'Dark Botanical theme toggle updates MaterialApp.themeMode and persists; Seasonal Rhythm persists',
      timeout: const Timeout(Duration(seconds: 25)),
      (WidgetTester tester) async {
        final db = createMemoryDb();
        final tempDir = Directory.systemTemp.createTempSync(
          'leafia_m10_settings_',
        );
        final fakeNotif = _FakeLocalNotificationsClient();
        final notifService = NotificationService(
          client: fakeNotif,
          clock: () => fixedNow,
        );
        final backupService = BackupService(
          documentsDirectoryProvider: () async => tempDir,
          clock: () => fixedNow,
        );
        final weatherService = WeatherDaylightService(
          httpClient: MockClient((_) async => http.Response('{}', 500)),
          clock: () => fixedNow,
        );

        try {
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                appDatabaseProvider.overrideWithValue(db),
                todayClockProvider.overrideWithValue(() => fixedNow),
                notificationServiceProvider.overrideWithValue(notifService),
                backupServiceProvider.overrideWithValue(backupService),
                weatherDaylightServiceProvider.overrideWithValue(weatherService),
              ],
              child: const LeafiaApp(),
            ),
          );
          await flushAsync(tester);

          // Defaults to ThemeMode.system and never prompts for notification permissions.
          MaterialApp currentApp() =>
              tester.widget<MaterialApp>(find.byType(MaterialApp));
          expect(currentApp().themeMode, ThemeMode.system);
          expect(fakeNotif.requestPermissionCalls, 0);

          final container = ProviderScope.containerOf(
            tester.element(find.byType(LeafiaApp)),
          );
          container.read(routerProvider).go('/settings');
          await flushAsync(tester);

          // Scroll to Appearance & Seasonal Rhythm card.
          final darkChip = find.byKey(const ValueKey('theme-mode-dark'));
          await tester.scrollUntilVisible(
            darkChip,
            260,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.ensureVisible(darkChip);
          await tester.pumpAndSettle();

          // Switch to Dark Botanical mode.
          await tester.tap(darkChip);
          await flushAsync(tester);

          expect(currentApp().themeMode, ThemeMode.dark);
          final darkScaffold = tester.widget<Scaffold>(
            find.byType(Scaffold).last,
          );
          expect(darkScaffold.backgroundColor, LeafiaDarkColors.canvas);

          var prefs = await SharedPreferences.getInstance();
          expect(prefs.getString(ThemeModeNotifier.prefsKey), 'dark');

          // Switch to Light mode and verify persistence.
          final lightChip = find.byKey(const ValueKey('theme-mode-light'));
          await tester.ensureVisible(lightChip);
          await tester.tap(lightChip);
          await flushAsync(tester);

          expect(currentApp().themeMode, ThemeMode.light);
          prefs = await SharedPreferences.getInstance();
          expect(prefs.getString(ThemeModeNotifier.prefsKey), 'light');

          // Switch back to System mode.
          final systemChip = find.byKey(const ValueKey('theme-mode-system'));
          await tester.ensureVisible(systemChip);
          await tester.tap(systemChip);
          await flushAsync(tester);
          expect(currentApp().themeMode, ThemeMode.system);

          // Toggle Seasonal Care Rhythm -> Monsoon–Winter -> Summer and verify persistence.
          final monsoonChip = find.byKey(
            const ValueKey('season-monsoonWinter'),
          );
          await tester.scrollUntilVisible(
            monsoonChip,
            200,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.ensureVisible(monsoonChip);
          await tester.pumpAndSettle();
          await tester.tap(monsoonChip);
          await flushAsync(tester);

          expect(
            find.text(SeasonalRhythm.monsoonWinter.subtitle),
            findsOneWidget,
          );
          prefs = await SharedPreferences.getInstance();
          expect(
            prefs.getString(SeasonalRhythmNotifier.prefsKey),
            SeasonalRhythm.monsoonWinter.name,
          );

          final summerChip = find.byKey(const ValueKey('season-summer'));
          await tester.ensureVisible(summerChip);
          await tester.tap(summerChip);
          await flushAsync(tester);

          expect(find.text(SeasonalRhythm.summer.subtitle), findsOneWidget);
          prefs = await SharedPreferences.getInstance();
          expect(
            prefs.getString(SeasonalRhythmNotifier.prefsKey),
            SeasonalRhythm.summer.name,
          );
        } finally {
          await teardownApp(tester, db);
          if (tempDir.existsSync()) {
            tempDir.deleteSync(recursive: true);
          }
        }
      },
    );

    testWidgets(
      'Reminder auto-sync is a strict no-op when reminders are disabled and never requests permissions on load',
      timeout: const Timeout(Duration(seconds: 20)),
      (WidgetTester tester) async {
        final weatherService = WeatherDaylightService(
          httpClient: MockClient((_) async => http.Response('{}', 500)),
          clock: () => fixedNow,
        );
        final dbDisabled = createMemoryDb();
        final fakeDisabled = _FakeLocalNotificationsClient();
        final serviceDisabled = NotificationService(
          client: fakeDisabled,
          clock: () => fixedNow,
        );

        try {
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                appDatabaseProvider.overrideWithValue(dbDisabled),
                todayClockProvider.overrideWithValue(() => fixedNow),
                notificationServiceProvider.overrideWithValue(serviceDisabled),
                weatherDaylightServiceProvider.overrideWithValue(weatherService),
              ],
              child: const LeafiaApp(),
            ),
          );
          await flushAsync(tester);

          final spaceId = await dbDisabled.spacesDao.createSpace(
            SpacesCompanion.insert(
              name: 'Veranda',
              lightLevel: LightLevel.brightIndirect,
            ),
          );
          final plantId = await dbDisabled.plantsDao.createPlant(
            PlantsCompanion.insert(
              nickname: 'Fernie',
              speciesName: 'Nephrolepis exaltata',
              spaceId: spaceId,
              potMaterial: PotMaterial.terracotta,
              wateringMethod: WateringMethod.topWater,
            ),
          );
          await dbDisabled.careDao.createSchedule(
            CareSchedulesCompanion.insert(
              plantId: plantId,
              taskType: CareTaskType.water,
              intervalDays: 5,
              nextDueAt: fixedNow,
            ),
          );
          await flushAsync(tester);

          expect(fakeDisabled.requestPermissionCalls, 0);
          expect(fakeDisabled.scheduled, isEmpty);
        } finally {
          await teardownApp(tester, dbDisabled);
        }
      },
    );

    testWidgets(
      'Reminder auto-sync reschedules when due tasks change while enabled without prompting permissions',
      timeout: const Timeout(Duration(seconds: 20)),
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({
          NotificationPreferences.morningEnabledKey: true,
          NotificationPreferences.morningHourKey: 8,
          NotificationPreferences.morningMinuteKey: 15,
        });

        final weatherService = WeatherDaylightService(
          httpClient: MockClient((_) async => http.Response('{}', 500)),
          clock: () => fixedNow,
        );
        final dbEnabled = createMemoryDb();
        final fakeEnabled = _FakeLocalNotificationsClient();
        final serviceEnabled = NotificationService(
          client: fakeEnabled,
          clock: () => fixedNow,
        );

        try {
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                appDatabaseProvider.overrideWithValue(dbEnabled),
                todayClockProvider.overrideWithValue(() => fixedNow),
                notificationServiceProvider.overrideWithValue(serviceEnabled),
                weatherDaylightServiceProvider.overrideWithValue(weatherService),
              ],
              child: const LeafiaApp(),
            ),
          );
          await flushAsync(tester);

          expect(fakeEnabled.requestPermissionCalls, 0);
          final beforeCount = fakeEnabled.scheduled.length;

          final spaceId = await dbEnabled.spacesDao.createSpace(
            SpacesCompanion.insert(
              name: 'East Sill',
              lightLevel: LightLevel.brightIndirect,
            ),
          );
          final plantId = await dbEnabled.plantsDao.createPlant(
            PlantsCompanion.insert(
              nickname: 'Pothos',
              speciesName: 'Epipremnum aureum',
              spaceId: spaceId,
              potMaterial: PotMaterial.ceramic,
              wateringMethod: WateringMethod.topWater,
            ),
          );
          await dbEnabled.careDao.createSchedule(
            CareSchedulesCompanion.insert(
              plantId: plantId,
              taskType: CareTaskType.water,
              intervalDays: 7,
              nextDueAt: DateTime(2026, 12, 27), // Overdue
            ),
          );
          await flushAsync(tester);

          expect(fakeEnabled.requestPermissionCalls, 0);
          expect(fakeEnabled.scheduled.length, greaterThan(beforeCount));
          final latest = fakeEnabled.scheduled.last;
          expect(latest.id, NotificationService.morningDigestId);
          expect(
            latest.androidScheduleMode,
            AndroidScheduleMode.inexactAllowWhileIdle,
          );
          expect(latest.payload, NotificationService.todayRoutePayload);
          expect(latest.body, contains('1 overdue'));
        } finally {
          await teardownApp(tester, dbEnabled);
        }
      },
    );

    testWidgets(
      'Notification tap payload "/today" navigates GoRouter to /today from /recipes',
      timeout: const Timeout(Duration(seconds: 20)),
      (WidgetTester tester) async {
        final db = createMemoryDb();
        final fakeNotif = _FakeLocalNotificationsClient();
        final notifService = NotificationService(
          client: fakeNotif,
          clock: () => fixedNow,
        );
        final weatherService = WeatherDaylightService(
          httpClient: MockClient((_) async => http.Response('{}', 500)),
          clock: () => fixedNow,
        );

        try {
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                appDatabaseProvider.overrideWithValue(db),
                todayClockProvider.overrideWithValue(() => fixedNow),
                notificationServiceProvider.overrideWithValue(notifService),
                weatherDaylightServiceProvider.overrideWithValue(weatherService),
              ],
              child: const LeafiaApp(),
            ),
          );
          await flushAsync(tester);

          expect(fakeNotif.initializeCalls, 1);
          expect(fakeNotif.capturedOnNotificationTap, isNotNull);
          expect(fakeNotif.requestPermissionCalls, 0);

          final container = ProviderScope.containerOf(
            tester.element(find.byType(LeafiaApp)),
          );
          final router = container.read(routerProvider);

          // Navigate to Recipes tab first.
          router.go('/recipes');
          await flushAsync(tester);
          expect(
            router.routeInformationProvider.value.uri.path,
            '/recipes',
          );

          // Simulate tapping a Leafia daily care notification with '/today' payload.
          fakeNotif.capturedOnNotificationTap!(
            NotificationService.todayRoutePayload,
          );
          await flushAsync(tester);

          expect(
            router.routeInformationProvider.value.uri.path,
            '/today',
          );
        } finally {
          await teardownApp(tester, db);
        }
      },
    );
  });
}
