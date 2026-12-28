import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leafia/core/services/notification_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

class _ScheduledCall {
  const _ScheduledCall({
    required this.id,
    required this.title,
    required this.body,
    required this.scheduledDate,
    required this.notificationDetails,
    required this.androidScheduleMode,
    required this.matchDateTimeComponents,
    required this.payload,
  });

  final int id;
  final String title;
  final String body;
  final tz.TZDateTime scheduledDate;
  final NotificationDetails notificationDetails;
  final AndroidScheduleMode androidScheduleMode;
  final DateTimeComponents? matchDateTimeComponents;
  final String? payload;
}

class _ShownCall {
  const _ShownCall({
    required this.id,
    required this.title,
    required this.body,
    required this.notificationDetails,
    required this.payload,
  });

  final int id;
  final String title;
  final String body;
  final NotificationDetails notificationDetails;
  final String? payload;
}

class _FakeLocalNotificationsClient implements LocalNotificationsClient {
  int initializeCalls = 0;
  int configureTimeZoneCalls = 0;
  int requestPermissionCalls = 0;
  int checkPermissionCalls = 0;

  bool permissionGrantResult = true;
  bool currentPermissionsGranted = false;

  final List<_ScheduledCall> scheduledCalls = <_ScheduledCall>[];
  final List<_ShownCall> shownCalls = <_ShownCall>[];
  final List<int> cancelledIds = <int>[];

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
    configureTimeZoneCalls++;
  }

  @override
  Future<bool> requestPermissionsOnInteraction() async {
    requestPermissionCalls++;
    currentPermissionsGranted = permissionGrantResult;
    return permissionGrantResult;
  }

  @override
  Future<bool> arePermissionsGranted() async {
    checkPermissionCalls++;
    return currentPermissionsGranted;
  }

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
    scheduledCalls.add(
      _ScheduledCall(
        id: id,
        title: title,
        body: body,
        scheduledDate: scheduledDate,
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
    shownCalls.add(
      _ShownCall(
        id: id,
        title: title,
        body: body,
        notificationDetails: notificationDetails,
        payload: payload,
      ),
    );
  }

  @override
  Future<void> cancel(int id) async {
    cancelledIds.add(id);
  }
}

void main() {
  setUpAll(() {
    tz_data.initializeTimeZones();
    tz.setLocalLocation(tz.UTC);
  });

  group('NotificationPreferences', () {
    test('defaults keep both reminders disabled to avoid first-launch prompts', () {
      const prefs = NotificationPreferences();
      expect(prefs.morningDigestEnabled, isFalse);
      expect(prefs.morningHour, 8);
      expect(prefs.morningMinute, 0);
      expect(prefs.eveningCheckEnabled, isFalse);
      expect(prefs.eveningHour, 19);
      expect(prefs.eveningMinute, 0);
      expect(prefs.anyEnabled, isFalse);
    });

    test('clamps out-of-range hour and minute values safely', () {
      const prefs = NotificationPreferences(
        morningDigestEnabled: true,
        morningHour: -4,
        morningMinute: 75,
        eveningCheckEnabled: true,
        eveningHour: 31,
        eveningMinute: -12,
      );

      expect(prefs.morningHour, 0);
      expect(prefs.morningMinute, 59);
      expect(prefs.eveningHour, 23);
      expect(prefs.eveningMinute, 0);
      expect(prefs.anyEnabled, isTrue);

      final copied = prefs.copyWith(morningHour: 99, eveningMinute: 65);
      expect(copied.morningHour, 23);
      expect(copied.eveningMinute, 59);
    });

    test('supports equality, hashCode, and JSON round-trip', () {
      const original = NotificationPreferences(
        morningDigestEnabled: true,
        morningHour: 7,
        morningMinute: 30,
        eveningCheckEnabled: true,
        eveningHour: 20,
        eveningMinute: 15,
      );

      final roundTripped = NotificationPreferences.fromJson(original.toJson());
      expect(roundTripped, equals(original));
      expect(roundTripped.hashCode, equals(original.hashCode));
    });

    test('persists and loads cleanly from SharedPreferences', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final sharedPrefs = await SharedPreferences.getInstance();

      // Empty storage yields safe defaults.
      expect(
        NotificationPreferences.loadFromPrefs(sharedPrefs),
        equals(const NotificationPreferences()),
      );

      const updated = NotificationPreferences(
        morningDigestEnabled: true,
        morningHour: 9,
        morningMinute: 15,
        eveningCheckEnabled: true,
        eveningHour: 20,
        eveningMinute: 45,
      );

      await updated.saveToPrefs(sharedPrefs);

      expect(
        sharedPrefs.getBool(NotificationPreferences.morningEnabledKey),
        isTrue,
      );
      expect(sharedPrefs.getInt(NotificationPreferences.morningHourKey), 9);
      expect(sharedPrefs.getInt(NotificationPreferences.morningMinuteKey), 15);
      expect(
        sharedPrefs.getBool(NotificationPreferences.eveningEnabledKey),
        isTrue,
      );
      expect(sharedPrefs.getInt(NotificationPreferences.eveningHourKey), 20);
      expect(sharedPrefs.getInt(NotificationPreferences.eveningMinuteKey), 45);

      final loaded = NotificationPreferences.loadFromPrefs(sharedPrefs);
      expect(loaded, equals(updated));
    });
  });

  group('FlutterLocalNotificationsClient Play Store & timezone configuration', () {
    test('initialization settings never request permissions on initialize', () {
      const darwin = FlutterLocalNotificationsClient.darwinInitSettings;
      expect(darwin.requestAlertPermission, isFalse);
      expect(darwin.requestBadgePermission, isFalse);
      expect(darwin.requestSoundPermission, isFalse);
      expect(darwin.requestProvisionalPermission, isFalse);
      expect(darwin.requestCriticalPermission, isFalse);

      expect(
        FlutterLocalNotificationsClient.androidInitSettings.defaultIcon,
        NotificationService.androidSmallIconName,
      );
    });

    test('configureLocalTimeZone sets valid IANA zone and falls back to UTC on errors', () async {
      final validClient = FlutterLocalNotificationsClient(
        localTimezoneProvider: () async => 'Asia/Dhaka',
      );
      await validClient.configureLocalTimeZone();
      expect(tz.local.name, 'Asia/Dhaka');

      final throwingClient = FlutterLocalNotificationsClient(
        localTimezoneProvider: () async =>
            throw StateError('Missing plugin channel'),
      );
      await throwingClient.configureLocalTimeZone();
      expect(tz.local.name, tz.UTC.name);

      final unknownZoneClient = FlutterLocalNotificationsClient(
        localTimezoneProvider: () async => 'Mars/Olympus_Mons',
      );
      await unknownZoneClient.configureLocalTimeZone();
      expect(tz.local.name, tz.UTC.name);
    });
  });

  group('NotificationService pure helpers', () {
    test('nextScheduledTime schedules today when before target time', () {
      final now = tz.TZDateTime(tz.UTC, 2026, 5, 10, 7, 59, 59);
      final next = NotificationService.nextScheduledTime(
        hour: 8,
        minute: 0,
        now: now,
      );
      expect(next, tz.TZDateTime(tz.UTC, 2026, 5, 10, 8, 0));
    });

    test('nextScheduledTime schedules tomorrow when at or after target time', () {
      final exactNow = tz.TZDateTime(tz.UTC, 2026, 5, 10, 8, 0, 0);
      expect(
        NotificationService.nextScheduledTime(
          hour: 8,
          minute: 0,
          now: exactNow,
        ),
        tz.TZDateTime(tz.UTC, 2026, 5, 11, 8, 0),
      );

      final afterNow = tz.TZDateTime(tz.UTC, 2026, 5, 10, 14, 25);
      expect(
        NotificationService.nextScheduledTime(
          hour: 8,
          minute: 0,
          now: afterNow,
        ),
        tz.TZDateTime(tz.UTC, 2026, 5, 11, 8, 0),
      );

      final yearEndNow = tz.TZDateTime(tz.UTC, 2026, 12, 31, 20, 0);
      expect(
        NotificationService.nextScheduledTime(
          hour: 8,
          minute: 30,
          now: yearEndNow,
        ),
        tz.TZDateTime(tz.UTC, 2027, 1, 1, 8, 30),
      );
    });

    test('copy builders produce calm botanical strings for zero, singular, plural, and overdue', () {
      final caughtUp = NotificationService.buildMorningCopy(
        dueTodayCount: 0,
        overdueCount: 0,
      );
      expect(caughtUp.title, isNotEmpty);
      expect(caughtUp.body.toLowerCase(), contains('caught up'));

      final singleDue = NotificationService.buildMorningCopy(
        dueTodayCount: 1,
        overdueCount: 0,
      );
      expect(singleDue.body, contains('1 plant care task'));

      final withOverdue = NotificationService.buildMorningCopy(
        dueTodayCount: 3,
        overdueCount: 1,
      );
      expect(withOverdue.body, contains('3 plant care tasks'));
      expect(withOverdue.body, contains('1 overdue'));

      final eveningDone = NotificationService.buildEveningCopy(
        remainingDueCount: 0,
      );
      expect(eveningDone.body.toLowerCase(), contains('tended'));

      final eveningPending = NotificationService.buildEveningCopy(
        remainingDueCount: 2,
      );
      expect(eveningPending.body, contains('2 plant care tasks'));
    });
  });

  group('NotificationService scheduling & permissions', () {
    late _FakeLocalNotificationsClient fakeClient;
    late NotificationService service;

    setUp(() {
      fakeClient = _FakeLocalNotificationsClient();
      service = NotificationService(
        client: fakeClient,
        clock: () => DateTime.utc(2026, 5, 10, 7, 30),
        locationProvider: () => tz.UTC,
      );
    });

    test('ensureInitialized initializes once and never requests permissions', () async {
      await service.ensureInitialized();
      await service.ensureInitialized();

      expect(service.isInitialized, isTrue);
      expect(fakeClient.configureTimeZoneCalls, 1);
      expect(fakeClient.initializeCalls, 1);
      expect(fakeClient.requestPermissionCalls, 0);
    });

    test('syncReminders strictly uses AndroidScheduleMode.inexactAllowWhileIdle and DateTimeComponents.time', () async {
      const prefs = NotificationPreferences(
        morningDigestEnabled: true,
        morningHour: 8,
        morningMinute: 15,
        eveningCheckEnabled: true,
        eveningHour: 19,
        eveningMinute: 30,
      );

      await service.syncReminders(
        prefs: prefs,
        dueTodayCount: 3,
        overdueCount: 1,
        now: DateTime.utc(2026, 5, 10, 7, 30),
      );

      expect(fakeClient.requestPermissionCalls, 0);
      expect(fakeClient.cancelledIds, isEmpty);
      expect(fakeClient.scheduledCalls, hasLength(2));

      final morning = fakeClient.scheduledCalls[0];
      expect(morning.id, NotificationService.morningDigestId);
      expect(
        morning.androidScheduleMode,
        AndroidScheduleMode.inexactAllowWhileIdle,
      );
      expect(morning.matchDateTimeComponents, DateTimeComponents.time);
      expect(morning.scheduledDate, tz.TZDateTime(tz.UTC, 2026, 5, 10, 8, 15));
      expect(
        morning.notificationDetails.android?.channelId,
        NotificationService.channelId,
      );
      expect(
        morning.notificationDetails.android?.channelName,
        NotificationService.channelName,
      );

      final evening = fakeClient.scheduledCalls[1];
      expect(evening.id, NotificationService.eveningCheckId);
      expect(
        evening.androidScheduleMode,
        AndroidScheduleMode.inexactAllowWhileIdle,
      );
      expect(evening.matchDateTimeComponents, DateTimeComponents.time);
      expect(evening.scheduledDate, tz.TZDateTime(tz.UTC, 2026, 5, 10, 19, 30));
    });

    test('toggling morning or evening off cancels the respective notification IDs', () async {
      await service.syncReminders(
        prefs: const NotificationPreferences(
          morningDigestEnabled: false,
          eveningCheckEnabled: true,
        ),
        dueTodayCount: 1,
        now: DateTime.utc(2026, 5, 10, 10, 0),
      );

      expect(fakeClient.cancelledIds, <int>[NotificationService.morningDigestId]);
      expect(fakeClient.scheduledCalls.map((c) => c.id), <int>[
        NotificationService.eveningCheckId,
      ]);

      fakeClient.cancelledIds.clear();
      fakeClient.scheduledCalls.clear();

      await service.syncReminders(
        prefs: const NotificationPreferences(
          morningDigestEnabled: true,
          eveningCheckEnabled: false,
        ),
        dueTodayCount: 2,
        now: DateTime.utc(2026, 5, 10, 10, 0),
      );

      expect(fakeClient.cancelledIds, <int>[NotificationService.eveningCheckId]);
      expect(fakeClient.scheduledCalls.map((c) => c.id), <int>[
        NotificationService.morningDigestId,
      ]);
      // 10:00 is past 08:00, so morning reminder schedules for tomorrow.
      expect(
        fakeClient.scheduledCalls.single.scheduledDate,
        tz.TZDateTime(tz.UTC, 2026, 5, 11, 8, 0),
      );
    });

    test('requestPermissionsOnInteraction delegates cleanly and arePermissionsGranted does not prompt', () async {
      fakeClient.currentPermissionsGranted = false;
      expect(await service.arePermissionsGranted(), isFalse);
      expect(fakeClient.checkPermissionCalls, 1);
      expect(fakeClient.requestPermissionCalls, 0);

      fakeClient.permissionGrantResult = true;
      expect(await service.requestPermissionsOnInteraction(), isTrue);
      expect(fakeClient.requestPermissionCalls, 1);
      expect(await service.arePermissionsGranted(), isTrue);

      fakeClient.permissionGrantResult = false;
      expect(await service.requestPermissionsOnInteraction(), isFalse);
      expect(fakeClient.requestPermissionCalls, 2);
    });

    test('sendTestReminder fires testReminderId and cancelAll cancels recurring IDs', () async {
      await service.sendTestReminder();

      expect(fakeClient.initializeCalls, 1);
      expect(fakeClient.requestPermissionCalls, 0);
      expect(fakeClient.shownCalls, hasLength(1));
      expect(
        fakeClient.shownCalls.single.id,
        NotificationService.testReminderId,
      );
      expect(
        fakeClient.shownCalls.single.notificationDetails.android?.channelId,
        NotificationService.channelId,
      );

      await service.cancelAll();
      expect(fakeClient.cancelledIds, <int>[
        NotificationService.morningDigestId,
        NotificationService.eveningCheckId,
      ]);
    });
  });
}
