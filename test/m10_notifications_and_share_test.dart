import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/core/constants/app_version.dart';
import 'package:leafia/core/services/backup_service.dart';
import 'package:leafia/core/services/notification_service.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/providers/database_providers.dart';
import 'package:leafia/data/providers/settings_providers.dart';
import 'package:leafia/data/seed/demo_seed.dart';
import 'package:leafia/features/settings/widgets/backup_section.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

class _RecordedSchedule {
  const _RecordedSchedule({
    required this.id,
    required this.notificationDetails,
    required this.androidScheduleMode,
    required this.matchDateTimeComponents,
    required this.payload,
  });

  final int id;
  final NotificationDetails notificationDetails;
  final AndroidScheduleMode androidScheduleMode;
  final DateTimeComponents? matchDateTimeComponents;
  final String? payload;
}

class _RecordedShow {
  const _RecordedShow({
    required this.id,
    required this.notificationDetails,
    required this.payload,
  });

  final int id;
  final NotificationDetails notificationDetails;
  final String? payload;
}

class _DeepLinkFakeNotificationsClient implements LocalNotificationsClient {
  int initializeCalls = 0;
  int requestPermissionCalls = 0;
  String? launchPayload;
  void Function(String? payload)? capturedTapCallback;

  final List<_RecordedSchedule> scheduled = <_RecordedSchedule>[];
  final List<_RecordedShow> shown = <_RecordedShow>[];
  final List<int> cancelled = <int>[];

  @override
  Future<bool> initialize({
    void Function(String? payload)? onNotificationTap,
  }) async {
    initializeCalls++;
    capturedTapCallback = onNotificationTap;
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
      _RecordedSchedule(
        id: id,
        notificationDetails: notificationDetails,
        androidScheduleMode: androidScheduleMode,
        matchDateTimeComponents: matchDateTimeComponents,
        payload: payload,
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
    shown.add(
      _RecordedShow(
        id: id,
        notificationDetails: notificationDetails,
        payload: payload,
      ),
    );
  }

  @override
  Future<void> cancel(int id) async {
    cancelled.add(id);
  }
}

void main() {
  final fixedNow = DateTime(2026, 12, 10, 9, 30);

  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    tz_data.initializeTimeZones();
    tz.setLocalLocation(tz.UTC);
  });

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

  group('AppVersion sync with pubspec.yaml', () {
    test('AppVersion matches pubspec.yaml version and share_plus dependency', () {
      final pubspecContent = File('pubspec.yaml').readAsStringSync();
      final match = RegExp(
        r'^version:\s*([^+\s]+)\+(\d+)\s*$',
        multiLine: true,
      ).firstMatch(pubspecContent);
      expect(match, isNotNull, reason: 'pubspec.yaml must declare version');

      final expectedName = match!.group(1)!;
      final expectedBuild = int.parse(match.group(2)!);
      final expectedFull = '$expectedName+$expectedBuild';

      expect(AppVersion.versionName, expectedName);
      expect(AppVersion.buildNumber, expectedBuild);
      expect(AppVersion.fullVersion, expectedFull);
      expect(pubspecContent, contains('share_plus:'));
    });
  });

  group('M10 Notification deep-link & ic_stat_leafia configuration', () {
    test(
      'uses ic_stat_leafia small icon, /today payloads, and inexactAllowWhileIdle',
      () async {
        expect(NotificationService.todayRoutePayload, '/today');
        expect(NotificationService.androidSmallIconName, 'ic_stat_leafia');
        expect(
          FlutterLocalNotificationsClient.androidInitSettings.defaultIcon,
          'ic_stat_leafia',
        );
        expect(
          FlutterLocalNotificationsClient
              .darwinInitSettings
              .requestAlertPermission,
          isFalse,
        );

        final fakeClient = _DeepLinkFakeNotificationsClient();
        final service = NotificationService(
          client: fakeClient,
          clock: () => DateTime.utc(2026, 12, 10, 7, 0),
          locationProvider: () => tz.UTC,
        );

        await service.syncReminders(
          prefs: const NotificationPreferences(
            morningDigestEnabled: true,
            eveningCheckEnabled: true,
          ),
          dueTodayCount: 2,
          overdueCount: 1,
          now: DateTime.utc(2026, 12, 10, 7, 0),
        );

        expect(fakeClient.requestPermissionCalls, 0);
        expect(fakeClient.scheduled, hasLength(2));
        for (final entry in fakeClient.scheduled) {
          expect(entry.payload, NotificationService.todayRoutePayload);
          expect(
            entry.notificationDetails.android?.icon,
            NotificationService.androidSmallIconName,
          );
          expect(
            entry.androidScheduleMode,
            AndroidScheduleMode.inexactAllowWhileIdle,
          );
          expect(entry.matchDateTimeComponents, DateTimeComponents.time);
        }

        await service.sendTestReminder();
        expect(fakeClient.shown, hasLength(1));
        expect(
          fakeClient.shown.single.payload,
          NotificationService.todayRoutePayload,
        );
        expect(
          fakeClient.shown.single.notificationDetails.android?.icon,
          NotificationService.androidSmallIconName,
        );
      },
    );

    test(
      'forwards tapped notification payloads and reads cold-launch payload',
      () async {
        final fakeClient = _DeepLinkFakeNotificationsClient()
          ..launchPayload = NotificationService.todayRoutePayload;
        final tappedPayloads = <String?>[];
        final service = NotificationService(
          client: fakeClient,
          clock: () => fixedNow,
          locationProvider: () => tz.UTC,
        );

        // Cold-launch payload lookup never prompts for permissions.
        final initialPayload = await service.getLaunchNotificationPayload();
        expect(initialPayload, '/today');
        expect(fakeClient.requestPermissionCalls, 0);

        // Initialize with tap callback.
        await service.ensureInitialized(
          onNotificationTap: tappedPayloads.add,
        );
        expect(fakeClient.initializeCalls, 1);
        expect(fakeClient.capturedTapCallback, isNotNull);

        fakeClient.capturedTapCallback!.call(
          NotificationService.todayRoutePayload,
        );
        expect(tappedPayloads, <String?>['/today']);

        // Updating callback after initialization keeps single init and routes
        // subsequent taps to the latest handler.
        final reboundPayloads = <String?>[];
        await service.ensureInitialized(
          onNotificationTap: reboundPayloads.add,
        );
        expect(fakeClient.initializeCalls, 1);

        fakeClient.capturedTapCallback!.call('/today');
        expect(reboundPayloads, <String?>['/today']);
        expect(tappedPayloads, <String?>['/today']);

        // Returns null when app was not launched via a notification.
        fakeClient.launchPayload = null;
        expect(await service.getLaunchNotificationPayload(), isNull);
      },
    );
  });

  group('M10 One-Tap Backup Sharing (BackupSection)', () {
    testWidgets(
      'export snackbar Share action and backup row Share button invoke backupShareHandlerProvider with >=48dp touch target',
      timeout: const Timeout(Duration(seconds: 20)),
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final tempDir = Directory.systemTemp.createTempSync(
          'leafia_m10_share_',
        );
        final dbFile = File(p.join(tempDir.path, 'leafia_db.sqlite'));
        final sharedFiles = <File>[];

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
            backupServiceProvider.overrideWithValue(backupService),
            backupShareHandlerProvider.overrideWithValue((File zipFile) async {
              sharedFiles.add(zipFile);
            }),
          ],
        );

        try {
          await tester.runAsync(
            () => DemoSeed.seedSampleData(
              container.read(appDatabaseProvider),
              now: fixedNow,
            ),
          );

          await tester.pumpWidget(
            UncontrolledProviderScope(
              container: container,
              child: MaterialApp(
                theme: LeafiaTheme.light(),
                home: const Scaffold(
                  body: SingleChildScrollView(child: BackupSection()),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          // 1. Export backup -> SnackBar includes a Share action button.
          await tester.tap(
            find.byKey(const ValueKey('export-backup-button')),
          );
          const expectedZipName = 'leafia_backup_20261210_093000.zip';
          await pumpUntilFound(
            tester,
            find.byKey(const ValueKey('backup-share-$expectedZipName')),
          );

          expect(find.textContaining('Backup saved'), findsOneWidget);
          final snackBarShareAction = find.descendant(
            of: find.byType(SnackBar),
            matching: find.text('Share'),
          );
          expect(snackBarShareAction, findsOneWidget);

          await tester.tap(snackBarShareAction);
          await tester.pumpAndSettle();

          expect(sharedFiles, hasLength(1));
          expect(p.basename(sharedFiles.single.path), expectedZipName);
          expect(sharedFiles.single.existsSync(), isTrue);

          // 2. Local backup row Share button has >=48dp touch target, tooltip,
          //    Icons.share_outlined, and invokes backupShareHandlerProvider.
          final shareButtonFinder = find.byKey(
            const ValueKey('backup-share-$expectedZipName'),
          );
          expect(shareButtonFinder, findsOneWidget);
          final shareButton = tester.widget<IconButton>(shareButtonFinder);
          expect(shareButton.tooltip, 'Share backup');
          expect(
            find.descendant(
              of: shareButtonFinder,
              matching: find.byIcon(Icons.share_outlined),
            ),
            findsOneWidget,
          );

          final buttonSize = tester.getSize(shareButtonFinder);
          expect(buttonSize.width, greaterThanOrEqualTo(48));
          expect(buttonSize.height, greaterThanOrEqualTo(48));

          await tester.tap(shareButtonFinder);
          await tester.pumpAndSettle();

          expect(sharedFiles, hasLength(2));
          expect(p.basename(sharedFiles.last.path), expectedZipName);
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
      'surfaces friendly snackbar error when share handler throws',
      timeout: const Timeout(Duration(seconds: 20)),
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final tempDir = Directory.systemTemp.createTempSync(
          'leafia_m10_share_err_',
        );
        final dbFile = File(p.join(tempDir.path, 'leafia_db.sqlite'));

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
            backupServiceProvider.overrideWithValue(backupService),
            backupShareHandlerProvider.overrideWithValue((File zipFile) async {
              throw StateError('Share sheet unavailable');
            }),
          ],
        );

        try {
          await tester.runAsync(
            () => DemoSeed.seedSampleData(
              container.read(appDatabaseProvider),
              now: fixedNow,
            ),
          );

          await tester.pumpWidget(
            UncontrolledProviderScope(
              container: container,
              child: MaterialApp(
                theme: LeafiaTheme.light(),
                home: const Scaffold(
                  body: SingleChildScrollView(child: BackupSection()),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          await tester.tap(
            find.byKey(const ValueKey('export-backup-button')),
          );
          const expectedZipName = 'leafia_backup_20261210_093000.zip';
          await pumpUntilFound(
            tester,
            find.byKey(const ValueKey('backup-share-$expectedZipName')),
          );

          await tester.tap(
            find.byKey(const ValueKey('backup-share-$expectedZipName')),
          );
          await tester.pumpAndSettle();

          expect(find.text('Could not share backup archive.'), findsOneWidget);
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
  });
}
