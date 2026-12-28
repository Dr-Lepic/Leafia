import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/core/constants/app_version.dart';
import 'package:leafia/core/services/backup_service.dart';
import 'package:leafia/core/services/notification_service.dart';
import 'package:leafia/core/services/weather_daylight_service.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/providers/database_providers.dart';
import 'package:leafia/data/providers/settings_providers.dart';
import 'package:leafia/data/seed/demo_seed.dart';
import 'package:leafia/features/settings/settings_screen.dart';
import 'package:leafia/main.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

class _ScheduledRecord {
  const _ScheduledRecord({
    required this.id,
    required this.title,
    required this.body,
    required this.scheduledDate,
    required this.androidScheduleMode,
    required this.matchDateTimeComponents,
  });

  final int id;
  final String title;
  final String body;
  final tz.TZDateTime scheduledDate;
  final AndroidScheduleMode androidScheduleMode;
  final DateTimeComponents? matchDateTimeComponents;
}

class _FakeLocalNotificationsClient implements LocalNotificationsClient {
  bool grantPermissions = true;
  int initializeCalls = 0;
  int requestPermissionCalls = 0;
  final List<_ScheduledRecord> scheduled = [];
  final List<int> shownIds = [];
  final List<int> cancelledIds = [];

  @override
  Future<bool> initialize({
    void Function(String? payload)? onNotificationTap,
  }) async {
    initializeCalls++;
    return true;
  }

  @override
  Future<String?> getLaunchNotificationPayload() async => null;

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
    return grantPermissions;
  }

  @override
  Future<bool> arePermissionsGranted() async => grantPermissions;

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
      _ScheduledRecord(
        id: id,
        title: title,
        body: body,
        scheduledDate: scheduledDate,
        androidScheduleMode: androidScheduleMode,
        matchDateTimeComponents: matchDateTimeComponents,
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
  }) async {
    shownIds.add(id);
  }

  @override
  Future<void> cancel(int id) async {
    cancelledIds.add(id);
  }
}

void main() {
  final fixedNow = DateTime(2026, 12, 10, 9, 30);

  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    tz_data.initializeTimeZones();
    tz.setLocalLocation(tz.UTC);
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

  Future<void> pumpUntilFound(
    WidgetTester tester,
    Finder finder, {
    Duration timeout = const Duration(seconds: 5),
  }) async {
    final stopwatch = Stopwatch()..start();
    while (stopwatch.elapsed < timeout) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
      if (finder.evaluate().isNotEmpty) {
        await tester.pumpAndSettle();
        return;
      }
    }
    await tester.pumpAndSettle();
  }

  Future<void> teardownApp(WidgetTester tester, AppDatabase? db) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    if (db != null) {
      await tester.runAsync(() => db.close());
    }
  }

  WeatherDaylightService createOfflineWeatherService() {
    final mockClient = MockClient(
      (_) async => throw const SocketException('Offline in test'),
    );
    return WeatherDaylightService(
      httpClient: mockClient,
      clock: () => fixedNow,
    );
  }

  group('SettingsScreen Milestone 5 widget tests', () {
    testWidgets(
      'initial load renders all Settings sections and never requests notification permission automatically',
      timeout: const Timeout(Duration(seconds: 15)),
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({});
        final db = createMemoryDb();
        final tempDir = Directory.systemTemp.createTempSync(
          'leafia_settings_init_',
        );
        final fakeNotif = _FakeLocalNotificationsClient();
        final notifService = NotificationService(
          client: fakeNotif,
          clock: () => fixedNow,
          locationProvider: () => tz.UTC,
        );
        final weatherService = createOfflineWeatherService();
        final backupService = BackupService(
          documentsDirectoryProvider: () async => tempDir,
          clock: () => fixedNow,
        );

        try {
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                appDatabaseProvider.overrideWithValue(db),
                todayClockProvider.overrideWithValue(() => fixedNow),
                notificationServiceProvider.overrideWithValue(notifService),
                weatherDaylightServiceProvider.overrideWithValue(
                  weatherService,
                ),
                backupServiceProvider.overrideWithValue(backupService),
              ],
              child: MaterialApp(
                theme: LeafiaTheme.light(),
                home: const SettingsScreen(),
              ),
            ),
          );
          await flushAsync(tester);

          expect(find.text('Settings & Backup'), findsOneWidget);
          expect(find.text('Daily Care Reminders'), findsOneWidget);
          expect(find.text('Morning Digest'), findsOneWidget);
          expect(find.text('08:00 AM'), findsOneWidget);
          expect(find.text('Evening Check-in'), findsOneWidget);
          expect(find.text('07:00 PM'), findsOneWidget);
          expect(find.text('Send Test Reminder'), findsOneWidget);

          // CRITICAL Play Store rule: zero automatic permission prompts on load!
          expect(fakeNotif.requestPermissionCalls, 0);

          // Weather & Daylight section defaults cleanly offline
          expect(find.text('Weather & Daylight Arc'), findsOneWidget);
          expect(find.text('Offline Daylight'), findsOneWidget);
          expect(
            find.text('Offline Default (6:00 AM – 6:00 PM)'),
            findsOneWidget,
          );
          expect(find.text('22°C • 64%'), findsOneWidget);

          // Scroll down to verify Local Backup and About & Privacy cards
          await tester.scrollUntilVisible(
            find.text(
              'Leafia v${AppVersion.versionName} • 100% Local & Offline',
            ),
            250,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();

          expect(find.text('Local ZIP Backup & Restore'), findsOneWidget);
          expect(find.text('Export Backup (.zip)'), findsOneWidget);
          expect(find.text('Import Backup (.zip)'), findsOneWidget);
          expect(
            find.text(
              'Leafia v${AppVersion.versionName} • 100% Local & Offline',
            ),
            findsOneWidget,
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
      'toggling Morning Digest requests permission on interaction, stays off when denied, and schedules inexact reminder when granted',
      timeout: const Timeout(Duration(seconds: 15)),
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({});
        final db = createMemoryDb();
        final tempDir = Directory.systemTemp.createTempSync(
          'leafia_settings_notif_',
        );
        final fakeNotif = _FakeLocalNotificationsClient()
          ..grantPermissions = false;
        final notifService = NotificationService(
          client: fakeNotif,
          clock: () => fixedNow,
          locationProvider: () => tz.UTC,
        );
        final weatherService = createOfflineWeatherService();
        final backupService = BackupService(
          documentsDirectoryProvider: () async => tempDir,
          clock: () => fixedNow,
        );

        try {
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                appDatabaseProvider.overrideWithValue(db),
                todayClockProvider.overrideWithValue(() => fixedNow),
                notificationServiceProvider.overrideWithValue(notifService),
                weatherDaylightServiceProvider.overrideWithValue(
                  weatherService,
                ),
                backupServiceProvider.overrideWithValue(backupService),
              ],
              child: MaterialApp(
                theme: LeafiaTheme.light(),
                home: const SettingsScreen(),
              ),
            ),
          );
          await flushAsync(tester);

          Switch morningSwitch() => tester.widget<Switch>(
            find.byKey(const ValueKey('morning-digest-switch')),
          );

          expect(morningSwitch().value, isFalse);
          expect(fakeNotif.requestPermissionCalls, 0);

          // Attempt toggle ON while permission is denied -> stays OFF with SnackBar
          await tester.tap(find.byKey(const ValueKey('morning-digest-switch')));
          await flushAsync(tester);

          expect(fakeNotif.requestPermissionCalls, 1);
          expect(morningSwitch().value, isFalse);
          expect(fakeNotif.scheduled, isEmpty);
          expect(
            find.textContaining('Notification permission was denied'),
            findsOneWidget,
          );

          // Now grant permission and toggle ON -> schedules inexact reminder & persists
          fakeNotif.grantPermissions = true;
          await tester.tap(find.byKey(const ValueKey('morning-digest-switch')));
          await flushAsync(tester);

          expect(fakeNotif.requestPermissionCalls, 2);
          expect(morningSwitch().value, isTrue);
          expect(fakeNotif.scheduled, hasLength(1));
          expect(
            fakeNotif.scheduled.first.id,
            NotificationService.morningDigestId,
          );
          expect(
            fakeNotif.scheduled.first.androidScheduleMode,
            AndroidScheduleMode.inexactAllowWhileIdle,
          );
          expect(
            fakeNotif.scheduled.first.matchDateTimeComponents,
            DateTimeComponents.time,
          );

          final prefs = await tester.runAsync(SharedPreferences.getInstance);
          final persisted = NotificationPreferences.loadFromPrefs(prefs!);
          expect(persisted.morningDigestEnabled, isTrue);

          // Send Test Reminder fires immediate test notification
          await tester.tap(
            find.byKey(const ValueKey('send-test-reminder-button')),
          );
          await flushAsync(tester);
          expect(
            fakeNotif.shownIds,
            contains(NotificationService.testReminderId),
          );
          expect(find.text('Test reminder sent'), findsOneWidget);
        } finally {
          await teardownApp(tester, db);
          if (tempDir.existsSync()) {
            tempDir.deleteSync(recursive: true);
          }
        }
      },
    );

    testWidgets(
      'selecting a city from CitySearchSheet updates weather summary, TodayWeatherContext, persists offline-safely, and supports Reset to Offline',
      timeout: const Timeout(Duration(seconds: 15)),
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({});
        final db = createMemoryDb();
        final tempDir = Directory.systemTemp.createTempSync(
          'leafia_settings_weather_',
        );
        final fakeNotif = _FakeLocalNotificationsClient();
        final notifService = NotificationService(
          client: fakeNotif,
          clock: () => fixedNow,
          locationProvider: () => tz.UTC,
        );

        var simulateOffline = false;
        final mockHttpClient = MockClient((request) async {
          if (simulateOffline) {
            throw const SocketException('Offline');
          }
          if (request.url.host == 'api.open-meteo.com') {
            return http.Response(
              jsonEncode({
                'current': {
                  'temperature_2m': 29.4,
                  'relative_humidity_2m': 72,
                },
                'daily': {
                  'sunrise': ['2026-12-10T06:31'],
                  'sunset': ['2026-12-10T17:12'],
                },
              }),
              200,
            );
          }
          return http.Response(jsonEncode({'results': []}), 200);
        });
        final weatherService = WeatherDaylightService(
          httpClient: mockHttpClient,
          clock: () => fixedNow,
        );
        final backupService = BackupService(
          documentsDirectoryProvider: () async => tempDir,
          clock: () => fixedNow,
        );

        final container = ProviderContainer(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            todayClockProvider.overrideWithValue(() => fixedNow),
            notificationServiceProvider.overrideWithValue(notifService),
            weatherDaylightServiceProvider.overrideWithValue(weatherService),
            backupServiceProvider.overrideWithValue(backupService),
          ],
        );

        try {
          await tester.pumpWidget(
            UncontrolledProviderScope(
              container: container,
              child: MaterialApp(
                theme: LeafiaTheme.light(),
                home: const SettingsScreen(),
              ),
            ),
          );
          await flushAsync(tester);

          // Open Choose City sheet
          final chooseCityFinder = find.byKey(
            const ValueKey('choose-city-button'),
          );
          await tester.scrollUntilVisible(
            chooseCityFinder,
            200,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          await tester.tap(chooseCityFinder);
          await tester.pumpAndSettle();

          expect(find.text('Offline Curated Cities'), findsOneWidget);
          expect(find.text('Dhaka, Bangladesh'), findsOneWidget);

          // Pick Dhaka -> fetches mock Open-Meteo data & persists
          await tester.tap(find.byKey(const ValueKey('city-option-Dhaka')));
          await flushAsync(tester);

          expect(find.text('Dhaka, Bangladesh'), findsOneWidget);
          expect(find.text('29°C • 72%'), findsOneWidget);
          expect(find.text('Cached Open-Meteo'), findsOneWidget);
          expect(find.text('Sunrise 06:31 AM'), findsOneWidget);
          expect(find.text('Sunset 05:12 PM'), findsOneWidget);

          // todayWeatherProvider reflects the live/cached snapshot
          final todayWeather = container.read(todayWeatherProvider);
          expect(todayWeather.temperatureC, 29);
          expect(todayWeather.humidityPercent, 72);

          // Persisted in SharedPreferences
          final savedLocation = await tester.runAsync(
            () => weatherService.loadSavedLocation(),
          );
          expect(savedLocation?.cityName, 'Dhaka');

          // Simulate going offline and refreshing -> falls back safely without throwing
          simulateOffline = true;
          await tester.tap(
            find.byKey(const ValueKey('refresh-weather-button')),
          );
          await flushAsync(tester);
          expect(find.text('Offline Daylight'), findsOneWidget);
          expect(find.text('Dhaka, Bangladesh'), findsOneWidget);

          // Reset to Offline clears saved location & returns to default 06:00–18:00
          final resetFinder = find.byKey(
            const ValueKey('reset-offline-weather-button'),
          );
          await tester.ensureVisible(resetFinder);
          await tester.pumpAndSettle();
          await tester.tap(resetFinder);
          await flushAsync(tester);

          expect(
            find.text('Offline Default (6:00 AM – 6:00 PM)'),
            findsOneWidget,
          );
          expect(find.text('22°C • 64%'), findsOneWidget);
          final cleared = await tester.runAsync(
            () => weatherService.loadSavedLocation(),
          );
          expect(cleared, isNull);
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          container.dispose();
          await tester.runAsync(() => db.close());
          if (tempDir.existsSync()) {
            tempDir.deleteSync(recursive: true);
          }
        }
      },
    );

    testWidgets(
      'exporting local ZIP backup lists it, restoring shows inspection confirmation dialog and restores DB, and deleting requires confirmation',
      timeout: const Timeout(Duration(seconds: 15)),
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({});
        final tempDir = Directory.systemTemp.createTempSync(
          'leafia_settings_backup_',
        );
        final dbFile = File(p.join(tempDir.path, 'leafia_db.sqlite'));
        final corruptFile = File(p.join(tempDir.path, 'corrupt.zip'))
          ..writeAsBytesSync(<int>[1, 2, 3, 4]);

        final fakeNotif = _FakeLocalNotificationsClient();
        final notifService = NotificationService(
          client: fakeNotif,
          clock: () => fixedNow,
          locationProvider: () => tz.UTC,
        );
        final weatherService = createOfflineWeatherService();
        final backupService = BackupService(
          documentsDirectoryProvider: () async => tempDir,
          databaseFileResolver: () async => dbFile,
          clock: () => fixedNow,
        );

        final container = ProviderContainer(
          overrides: [
            appDatabaseProvider.overrideWith((ref) {
              final db = AppDatabase(
                DatabaseConnection(
                  NativeDatabase(dbFile),
                  closeStreamsSynchronously: true,
                ),
              );
              ref.onDispose(db.close);
              return db;
            }),
            todayClockProvider.overrideWithValue(() => fixedNow),
            notificationServiceProvider.overrideWithValue(notifService),
            weatherDaylightServiceProvider.overrideWithValue(weatherService),
            backupServiceProvider.overrideWithValue(backupService),
            backupZipFilePickerProvider.overrideWithValue(
              () async => corruptFile,
            ),
          ],
        );

        try {
          // Seed sample garden in the live file-backed SQLite DB
          await tester.runAsync(
            () => DemoSeed.seedSampleData(
              container.read(appDatabaseProvider),
              now: fixedNow,
            ),
          );
          final initialPlants = await tester.runAsync(
            () => container
                .read(appDatabaseProvider)
                .select(container.read(appDatabaseProvider).plants)
                .get(),
          );
          expect(initialPlants, isNotEmpty);
          final expectedPlantCount = initialPlants!.length;

          await tester.pumpWidget(
            UncontrolledProviderScope(
              container: container,
              child: MaterialApp(
                theme: LeafiaTheme.light(),
                home: const SettingsScreen(),
              ),
            ),
          );
          await flushAsync(tester);

          // Scroll to Local Backup section
          final exportButtonFinder = find.byKey(
            const ValueKey('export-backup-button'),
          );
          await tester.scrollUntilVisible(
            exportButtonFinder,
            300,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();

          expect(find.byKey(const ValueKey('empty-local-backups')), findsOneWidget);

          // 1. Export local ZIP backup
          await tester.tap(exportButtonFinder);
          const expectedZipName = 'leafia_backup_20261210_093000.zip';
          await pumpUntilFound(
            tester,
            find.byKey(const ValueKey('local-backup-item-$expectedZipName')),
          );

          expect(
            find.byKey(const ValueKey('local-backup-item-$expectedZipName')),
            findsOneWidget,
          );
          expect(find.textContaining('Backup saved'), findsOneWidget);

          // 2. Import corrupt ZIP -> displays BackupException SnackBar without opening dialog
          final importButtonFinder = find.byKey(
            const ValueKey('import-backup-button'),
          );
          await tester.ensureVisible(importButtonFinder);
          await tester.pumpAndSettle();
          await tester.tap(importButtonFinder);
          await pumpUntilFound(
            tester,
            find.textContaining('corrupted or not a valid ZIP'),
          );
          expect(
            find.text('Replace current garden with this backup?'),
            findsNothing,
          );
          expect(
            find.textContaining('corrupted or not a valid ZIP'),
            findsOneWidget,
          );

          // 3. Wipe live plants, then Restore via inspected confirmation dialog
          await tester.runAsync(() async {
            final liveDb = container.read(appDatabaseProvider);
            await liveDb.delete(liveDb.plants).go();
          });
          final wipedPlants = await tester.runAsync(
            () => container
                .read(appDatabaseProvider)
                .select(container.read(appDatabaseProvider).plants)
                .get(),
          );
          expect(wipedPlants, isEmpty);

          final restoreFinder = find.byKey(
            const ValueKey('restore-backup-$expectedZipName'),
          );
          await tester.scrollUntilVisible(
            restoreFinder,
            200,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          await tester.tap(restoreFinder);
          await pumpUntilFound(
            tester,
            find.text('Replace current garden with this backup?'),
          );

          // Confirmation dialog displays inspection details
          expect(
            find.text('Replace current garden with this backup?'),
            findsOneWidget,
          );
          expect(find.text('$expectedPlantCount'), findsOneWidget);
          expect(find.text('Restore Garden'), findsOneWidget);

          await tester.tap(find.byKey(const ValueKey('confirm-restore-button')));
          await pumpUntilFound(tester, find.textContaining('Garden restored'));

          expect(find.textContaining('Garden restored'), findsOneWidget);

          // Re-reading appDatabaseProvider (invalidated on restore) has all plants back!
          final restoredPlants = await tester.runAsync(
            () => container
                .read(appDatabaseProvider)
                .select(container.read(appDatabaseProvider).plants)
                .get(),
          );
          expect(restoredPlants, hasLength(expectedPlantCount));

          // 4. Deleting a backup requires confirmation dialog
          final deleteFinder = find.byKey(
            const ValueKey('delete-backup-$expectedZipName'),
          );
          await tester.ensureVisible(deleteFinder);
          await tester.pumpAndSettle();
          await tester.tap(deleteFinder);
          await tester.pumpAndSettle();

          expect(find.text('Delete Local Backup?'), findsOneWidget);

          // Cancel preserves backup
          await tester.tap(
            find.byKey(const ValueKey('cancel-delete-backup-button')),
          );
          await tester.pumpAndSettle();
          expect(
            find.byKey(const ValueKey('local-backup-item-$expectedZipName')),
            findsOneWidget,
          );

          // Confirm deletes backup
          await tester.tap(deleteFinder);
          await tester.pumpAndSettle();
          await tester.tap(
            find.byKey(const ValueKey('confirm-delete-backup-button')),
          );
          await tester.pump();
          await pumpUntilFound(
            tester,
            find.byKey(const ValueKey('empty-local-backups')),
          );

          expect(
            find.byKey(const ValueKey('local-backup-item-$expectedZipName')),
            findsNothing,
          );
          expect(
            find.byKey(const ValueKey('empty-local-backups')),
            findsOneWidget,
          );
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await tester.runAsync(() async {
            container.dispose();
            await Future<void>.delayed(const Duration(milliseconds: 50));
          });
          if (tempDir.existsSync()) {
            tempDir.deleteSync(recursive: true);
          }
        }
      },
    );

    testWidgets(
      'tapping Settings gear icon on RecipesScreen navigates via GoRouter to SettingsScreen and back',
      timeout: const Timeout(Duration(seconds: 15)),
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({});
        final db = createMemoryDb();
        final tempDir = Directory.systemTemp.createTempSync(
          'leafia_settings_nav_',
        );
        final fakeNotif = _FakeLocalNotificationsClient();
        final notifService = NotificationService(
          client: fakeNotif,
          clock: () => fixedNow,
          locationProvider: () => tz.UTC,
        );
        final weatherService = createOfflineWeatherService();
        final backupService = BackupService(
          documentsDirectoryProvider: () async => tempDir,
          clock: () => fixedNow,
        );

        try {
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                appDatabaseProvider.overrideWithValue(db),
                todayClockProvider.overrideWithValue(() => fixedNow),
                notificationServiceProvider.overrideWithValue(notifService),
                weatherDaylightServiceProvider.overrideWithValue(
                  weatherService,
                ),
                backupServiceProvider.overrideWithValue(backupService),
              ],
              child: const LeafiaApp(),
            ),
          );
          await flushAsync(tester);

          // Navigate to Recipes tab
          await tester.tap(find.text('Recipes'));
          await tester.pumpAndSettle();
          expect(find.text('Mixes & Nutrition'), findsOneWidget);

          // Tap Settings gear icon -> navigates to /settings
          await tester.tap(
            find.byKey(const ValueKey('recipes-settings-button')),
          );
          await flushAsync(tester);

          expect(find.text('Settings & Backup'), findsOneWidget);
          expect(find.text('Daily Care Reminders'), findsOneWidget);
          expect(fakeNotif.requestPermissionCalls, 0);

          // Tap back button -> returns to Recipes tab
          await tester.tap(find.byKey(const ValueKey('settings-back-button')));
          await tester.pumpAndSettle();
          expect(find.text('Mixes & Nutrition'), findsOneWidget);
        } finally {
          await teardownApp(tester, db);
          if (tempDir.existsSync()) {
            tempDir.deleteSync(recursive: true);
          }
        }
      },
    );
  });
}
