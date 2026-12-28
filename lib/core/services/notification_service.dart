import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Immutable user preferences for Leafia's daily local care reminders.
///
/// Both reminders default to disabled so the app never prompts for notification
/// permissions on first launch.
@immutable
class NotificationPreferences {
  const NotificationPreferences({
    this.morningDigestEnabled = false,
    int morningHour = defaultMorningHour,
    int morningMinute = defaultMorningMinute,
    this.eveningCheckEnabled = false,
    int eveningHour = defaultEveningHour,
    int eveningMinute = defaultEveningMinute,
  }) : morningHour = morningHour < 0
           ? 0
           : (morningHour > 23 ? 23 : morningHour),
       morningMinute = morningMinute < 0
           ? 0
           : (morningMinute > 59 ? 59 : morningMinute),
       eveningHour = eveningHour < 0
           ? 0
           : (eveningHour > 23 ? 23 : eveningHour),
       eveningMinute = eveningMinute < 0
           ? 0
           : (eveningMinute > 59 ? 59 : eveningMinute);

  static const int defaultMorningHour = 8;
  static const int defaultMorningMinute = 0;
  static const int defaultEveningHour = 19;
  static const int defaultEveningMinute = 0;

  static const String morningEnabledKey = 'leafia_notif_morning_enabled';
  static const String morningHourKey = 'leafia_notif_morning_hour';
  static const String morningMinuteKey = 'leafia_notif_morning_minute';
  static const String eveningEnabledKey = 'leafia_notif_evening_enabled';
  static const String eveningHourKey = 'leafia_notif_evening_hour';
  static const String eveningMinuteKey = 'leafia_notif_evening_minute';

  final bool morningDigestEnabled;
  final int morningHour;
  final int morningMinute;
  final bool eveningCheckEnabled;
  final int eveningHour;
  final int eveningMinute;

  /// Whether at least one daily reminder is enabled.
  bool get anyEnabled => morningDigestEnabled || eveningCheckEnabled;

  NotificationPreferences copyWith({
    bool? morningDigestEnabled,
    int? morningHour,
    int? morningMinute,
    bool? eveningCheckEnabled,
    int? eveningHour,
    int? eveningMinute,
  }) {
    return NotificationPreferences(
      morningDigestEnabled: morningDigestEnabled ?? this.morningDigestEnabled,
      morningHour: morningHour ?? this.morningHour,
      morningMinute: morningMinute ?? this.morningMinute,
      eveningCheckEnabled: eveningCheckEnabled ?? this.eveningCheckEnabled,
      eveningHour: eveningHour ?? this.eveningHour,
      eveningMinute: eveningMinute ?? this.eveningMinute,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'morningDigestEnabled': morningDigestEnabled,
      'morningHour': morningHour,
      'morningMinute': morningMinute,
      'eveningCheckEnabled': eveningCheckEnabled,
      'eveningHour': eveningHour,
      'eveningMinute': eveningMinute,
    };
  }

  factory NotificationPreferences.fromJson(Map<String, dynamic> json) {
    return NotificationPreferences(
      morningDigestEnabled: json['morningDigestEnabled'] is bool
          ? json['morningDigestEnabled'] as bool
          : false,
      morningHour: json['morningHour'] is int
          ? json['morningHour'] as int
          : defaultMorningHour,
      morningMinute: json['morningMinute'] is int
          ? json['morningMinute'] as int
          : defaultMorningMinute,
      eveningCheckEnabled: json['eveningCheckEnabled'] is bool
          ? json['eveningCheckEnabled'] as bool
          : false,
      eveningHour: json['eveningHour'] is int
          ? json['eveningHour'] as int
          : defaultEveningHour,
      eveningMinute: json['eveningMinute'] is int
          ? json['eveningMinute'] as int
          : defaultEveningMinute,
    );
  }

  /// Loads preferences from [SharedPreferences], falling back to safe defaults.
  static NotificationPreferences loadFromPrefs(SharedPreferences prefs) {
    return NotificationPreferences(
      morningDigestEnabled: prefs.getBool(morningEnabledKey) ?? false,
      morningHour: prefs.getInt(morningHourKey) ?? defaultMorningHour,
      morningMinute: prefs.getInt(morningMinuteKey) ?? defaultMorningMinute,
      eveningCheckEnabled: prefs.getBool(eveningEnabledKey) ?? false,
      eveningHour: prefs.getInt(eveningHourKey) ?? defaultEveningHour,
      eveningMinute: prefs.getInt(eveningMinuteKey) ?? defaultEveningMinute,
    );
  }

  /// Persists these preferences into [SharedPreferences].
  Future<void> saveToPrefs(SharedPreferences prefs) async {
    await Future.wait<bool>(<Future<bool>>[
      prefs.setBool(morningEnabledKey, morningDigestEnabled),
      prefs.setInt(morningHourKey, morningHour),
      prefs.setInt(morningMinuteKey, morningMinute),
      prefs.setBool(eveningEnabledKey, eveningCheckEnabled),
      prefs.setInt(eveningHourKey, eveningHour),
      prefs.setInt(eveningMinuteKey, eveningMinute),
    ]);
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is NotificationPreferences &&
        other.morningDigestEnabled == morningDigestEnabled &&
        other.morningHour == morningHour &&
        other.morningMinute == morningMinute &&
        other.eveningCheckEnabled == eveningCheckEnabled &&
        other.eveningHour == eveningHour &&
        other.eveningMinute == eveningMinute;
  }

  @override
  int get hashCode => Object.hash(
    morningDigestEnabled,
    morningHour,
    morningMinute,
    eveningCheckEnabled,
    eveningHour,
    eveningMinute,
  );

  @override
  String toString() {
    return 'NotificationPreferences('
        'morningDigestEnabled: $morningDigestEnabled, '
        'morningHour: $morningHour, '
        'morningMinute: $morningMinute, '
        'eveningCheckEnabled: $eveningCheckEnabled, '
        'eveningHour: $eveningHour, '
        'eveningMinute: $eveningMinute)';
  }
}

/// Testable backend abstraction wrapping platform local notifications.
abstract interface class LocalNotificationsClient {
  /// Initializes the underlying notification plugin without requesting any
  /// runtime OS notification permissions.
  ///
  /// When provided, [onNotificationTap] is invoked with the notification's
  /// payload when the user taps a delivered notification.
  Future<bool> initialize({
    void Function(String? payload)? onNotificationTap,
  });

  /// Returns the payload of the notification that launched the app from a
  /// terminated state, or `null` if the app was not launched via a
  /// notification.
  Future<String?> getLaunchNotificationPayload();

  /// Loads the timezone database and configures the local timezone with a safe
  /// UTC fallback when lookup fails.
  Future<void> configureLocalTimeZone();

  /// Explicitly requests OS notification permissions upon direct user
  /// interaction (e.g., enabling a reminder toggle or sending a test alert).
  Future<bool> requestPermissionsOnInteraction();

  /// Checks whether notification permissions are currently granted without
  /// triggering a system prompt.
  Future<bool> arePermissionsGranted();

  /// Schedules a timezone-aware notification.
  Future<void> zonedSchedule({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime scheduledDate,
    required NotificationDetails notificationDetails,
    required AndroidScheduleMode androidScheduleMode,
    DateTimeComponents? matchDateTimeComponents,
    String? payload,
  });

  /// Displays an immediate notification.
  Future<void> show({
    required int id,
    required String title,
    required String body,
    required NotificationDetails notificationDetails,
    String? payload,
  });

  /// Cancels a scheduled or active notification by [id].
  Future<void> cancel(int id);
}

/// Production [LocalNotificationsClient] backed by
/// [FlutterLocalNotificationsPlugin] and [FlutterTimezone].
class FlutterLocalNotificationsClient implements LocalNotificationsClient {
  FlutterLocalNotificationsClient({
    FlutterLocalNotificationsPlugin? plugin,
    Future<String> Function()? localTimezoneProvider,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin(),
       _localTimezoneProvider =
           localTimezoneProvider ?? _defaultLocalTimezoneProvider;

  /// Android initialization icon configuration (monochrome status-bar leaf).
  static const AndroidInitializationSettings androidInitSettings =
      AndroidInitializationSettings(NotificationService.androidSmallIconName);

  /// Darwin initialization settings that strictly suppress first-launch
  /// permission prompts.
  static const DarwinInitializationSettings darwinInitSettings =
      DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
        requestProvisionalPermission: false,
        requestCriticalPermission: false,
      );

  /// Combined cross-platform initialization settings (zero permission prompts).
  static const InitializationSettings initializationSettings =
      InitializationSettings(
        android: androidInitSettings,
        iOS: darwinInitSettings,
        macOS: darwinInitSettings,
      );

  final FlutterLocalNotificationsPlugin _plugin;
  final Future<String> Function() _localTimezoneProvider;

  static Future<String> _defaultLocalTimezoneProvider() async {
    final timezoneInfo = await FlutterTimezone.getLocalTimezone();
    return timezoneInfo.identifier;
  }

  @override
  Future<bool> initialize({
    void Function(String? payload)? onNotificationTap,
  }) async {
    if (kIsWeb || !_supportsPluginPlatform) {
      return true;
    }
    final result = await _plugin.initialize(
      settings: initializationSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        onNotificationTap?.call(response.payload);
      },
    );
    return result ?? true;
  }

  @override
  Future<String?> getLaunchNotificationPayload() async {
    if (kIsWeb || !_supportsPluginPlatform) {
      return null;
    }
    final details = await _plugin.getNotificationAppLaunchDetails();
    if (details == null || !details.didNotificationLaunchApp) {
      return null;
    }
    final payload = details.notificationResponse?.payload;
    if (payload == null || payload.trim().isEmpty) {
      return null;
    }
    return payload;
  }

  @override
  Future<void> configureLocalTimeZone() async {
    if (tz.timeZoneDatabase.locations.isEmpty) {
      tz_data.initializeTimeZones();
    }
    try {
      final identifier = await _localTimezoneProvider();
      if (identifier.trim().isEmpty) {
        tz.setLocalLocation(tz.UTC);
        return;
      }
      tz.setLocalLocation(tz.getLocation(identifier));
    } catch (_) {
      tz.setLocalLocation(tz.UTC);
    }
  }

  @override
  Future<bool> requestPermissionsOnInteraction() async {
    if (kIsWeb) {
      return true;
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      final granted = await android?.requestNotificationsPermission();
      return granted ?? true;
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final ios = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      if (ios == null) return true;
      final granted = await ios.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      return granted ?? false;
    }
    if (defaultTargetPlatform == TargetPlatform.macOS) {
      final macos = _plugin
          .resolvePlatformSpecificImplementation<
            MacOSFlutterLocalNotificationsPlugin
          >();
      if (macos == null) return true;
      final granted = await macos.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      return granted ?? false;
    }
    return true;
  }

  @override
  Future<bool> arePermissionsGranted() async {
    if (kIsWeb) {
      return true;
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      final enabled = await android?.areNotificationsEnabled();
      return enabled ?? true;
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final ios = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      if (ios == null) return true;
      final options = await ios.checkPermissions();
      return options?.isEnabled ?? false;
    }
    if (defaultTargetPlatform == TargetPlatform.macOS) {
      final macos = _plugin
          .resolvePlatformSpecificImplementation<
            MacOSFlutterLocalNotificationsPlugin
          >();
      if (macos == null) return true;
      final options = await macos.checkPermissions();
      return options?.isEnabled ?? false;
    }
    return true;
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
    if (kIsWeb || !_supportsPluginPlatform) {
      return;
    }
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: scheduledDate,
      notificationDetails: notificationDetails,
      androidScheduleMode: androidScheduleMode,
      matchDateTimeComponents: matchDateTimeComponents,
      payload: payload,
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
    if (kIsWeb || !_supportsPluginPlatform) {
      return;
    }
    await _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: notificationDetails,
      payload: payload,
    );
  }

  @override
  Future<void> cancel(int id) async {
    if (kIsWeb || !_supportsPluginPlatform) {
      return;
    }
    await _plugin.cancel(id: id);
  }

  bool get _supportsPluginPlatform =>
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS ||
      defaultTargetPlatform == TargetPlatform.macOS;
}

/// Play Store–compliant local notifications service for Leafia.
///
/// Strictly schedules daily digests using
/// [AndroidScheduleMode.inexactAllowWhileIdle] and defers OS permission prompts
/// until explicit user interaction via [requestPermissionsOnInteraction].
class NotificationService {
  NotificationService({
    LocalNotificationsClient? client,
    DateTime Function()? clock,
    tz.Location Function()? locationProvider,
    this._onNotificationTap,
  }) : _client = client ?? FlutterLocalNotificationsClient(),
       _clock = clock ?? DateTime.now,
       _locationProvider = locationProvider ?? _defaultLocationProvider;

  static const int morningDigestId = 1001;
  static const int eveningCheckId = 1002;
  static const int testReminderId = 1099;

  /// Deep-link route payload embedded in all care notifications.
  static const String todayRoutePayload = '/today';

  /// Monochrome Android drawable resource name for the status-bar icon.
  static const String androidSmallIconName = 'ic_stat_leafia';

  static const String channelId = 'leafia_daily_care';
  static const String channelName = 'Daily Plant Care';
  static const String channelDescription =
      'Gentle daily reminders for potted plant watering and care.';

  final LocalNotificationsClient _client;
  final DateTime Function() _clock;
  final tz.Location Function() _locationProvider;

  void Function(String? payload)? _onNotificationTap;
  bool _initialized = false;
  Future<void>? _initializingFuture;

  /// Whether [ensureInitialized] has completed.
  bool get isInitialized => _initialized;

  static tz.Location _defaultLocationProvider() {
    try {
      return tz.local;
    } catch (_) {
      return tz.UTC;
    }
  }

  void _handleNotificationTap(String? payload) {
    _onNotificationTap?.call(payload);
  }

  /// Ensures timezone data and the local notifications plugin are initialized.
  ///
  /// Never triggers a runtime OS permission prompt. If [onNotificationTap] is
  /// supplied, it is registered (or updated) to receive tapped notification
  /// payloads for deep-linking (e.g. [todayRoutePayload]).
  Future<void> ensureInitialized({
    void Function(String? payload)? onNotificationTap,
  }) async {
    if (onNotificationTap != null) {
      _onNotificationTap = onNotificationTap;
    }
    if (_initialized) return;
    final inFlight = _initializingFuture;
    if (inFlight != null) {
      await inFlight;
      return;
    }
    final future = _initializeInternal();
    _initializingFuture = future;
    try {
      await future;
    } finally {
      _initializingFuture = null;
    }
  }

  Future<void> _initializeInternal() async {
    await _client.configureLocalTimeZone();
    await _client.initialize(onNotificationTap: _handleNotificationTap);
    _initialized = true;
  }

  /// Returns the notification payload when the app was cold-launched by
  /// tapping a local notification (e.g. [todayRoutePayload]), or `null`
  /// otherwise. Never prompts for permissions.
  Future<String?> getLaunchNotificationPayload() {
    return _client.getLaunchNotificationPayload();
  }

  /// Explicitly requests OS notification permissions on user interaction.
  Future<bool> requestPermissionsOnInteraction() async {
    await ensureInitialized();
    return _client.requestPermissionsOnInteraction();
  }

  /// Checks whether notification permissions are currently granted without
  /// triggering a permission prompt.
  Future<bool> arePermissionsGranted() async {
    await ensureInitialized();
    return _client.arePermissionsGranted();
  }

  /// Computes the next wall-clock occurrence of [hour]:[minute] in [now]'s
  /// timezone: today if strictly after [now], otherwise tomorrow.
  static tz.TZDateTime nextScheduledTime({
    required int hour,
    required int minute,
    required tz.TZDateTime now,
  }) {
    final safeHour = hour.clamp(0, 23);
    final safeMinute = minute.clamp(0, 59);
    final todayTarget = tz.TZDateTime(
      now.location,
      now.year,
      now.month,
      now.day,
      safeHour,
      safeMinute,
    );
    if (todayTarget.isAfter(now)) {
      return todayTarget;
    }
    return tz.TZDateTime(
      now.location,
      now.year,
      now.month,
      now.day + 1,
      safeHour,
      safeMinute,
    );
  }

  /// Builds calm botanical copy for the daily morning digest notification.
  static ({String title, String body}) buildMorningCopy({
    required int dueTodayCount,
    required int overdueCount,
  }) {
    final safeDue = dueTodayCount < 0 ? 0 : dueTodayCount;
    final safeOverdue = overdueCount < 0 ? 0 : overdueCount;

    if (safeDue == 0 && safeOverdue == 0) {
      return (
        title: 'Morning check-in',
        body:
            'Your indoor garden is all caught up today. Enjoy a quiet look at your leaves.',
      );
    }

    if (safeDue == 0) {
      return (
        title: 'Morning plant care',
        body:
            '${_pluralizeTask(safeOverdue)} ready for a gentle catch-up today.',
      );
    }

    if (safeOverdue == 0) {
      return (
        title: 'Morning plant care',
        body:
            '${_pluralizeTask(safeDue)} due today. Check soil moisture before watering.',
      );
    }

    if (safeDue >= safeOverdue) {
      return (
        title: 'Morning plant care',
        body:
            '${_pluralizeTask(safeDue)} ready today ($safeOverdue overdue). Check soil before watering.',
      );
    }

    return (
      title: 'Morning plant care',
      body:
          '${_pluralizeTask(safeDue)} due today and $safeOverdue overdue. Check soil before watering.',
    );
  }

  /// Builds calm botanical copy for the optional evening check-in notification.
  static ({String title, String body}) buildEveningCopy({
    required int remainingDueCount,
  }) {
    final safeRemaining = remainingDueCount < 0 ? 0 : remainingDueCount;

    if (safeRemaining == 0) {
      return (
        title: 'Evening garden check',
        body:
            'Everything is tended for today. Your potted plants are resting well tonight.',
      );
    }

    return (
      title: 'Evening plant check-in',
      body:
          '${_pluralizeTask(safeRemaining)} still waiting today — a quick check before winding down.',
    );
  }

  /// Synchronizes Leafia's morning and evening daily reminders with [prefs].
  ///
  /// Always uses [AndroidScheduleMode.inexactAllowWhileIdle] and never prompts
  /// for permissions.
  Future<void> syncReminders({
    required NotificationPreferences prefs,
    required int dueTodayCount,
    int overdueCount = 0,
    DateTime? now,
  }) async {
    await ensureInitialized();
    final location = _locationProvider();
    final referenceTime = now ?? _clock();
    final zonedNow = referenceTime is tz.TZDateTime
        ? referenceTime
        : tz.TZDateTime.from(referenceTime, location);
    final details = _buildNotificationDetails();

    if (prefs.morningDigestEnabled) {
      final copy = buildMorningCopy(
        dueTodayCount: dueTodayCount,
        overdueCount: overdueCount,
      );
      final scheduledDate = nextScheduledTime(
        hour: prefs.morningHour,
        minute: prefs.morningMinute,
        now: zonedNow,
      );
      await _client.zonedSchedule(
        id: morningDigestId,
        title: copy.title,
        body: copy.body,
        scheduledDate: scheduledDate,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
        payload: todayRoutePayload,
      );
    } else {
      await _client.cancel(morningDigestId);
    }

    if (prefs.eveningCheckEnabled) {
      final copy = buildEveningCopy(remainingDueCount: dueTodayCount);
      final scheduledDate = nextScheduledTime(
        hour: prefs.eveningHour,
        minute: prefs.eveningMinute,
        now: zonedNow,
      );
      await _client.zonedSchedule(
        id: eveningCheckId,
        title: copy.title,
        body: copy.body,
        scheduledDate: scheduledDate,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
        payload: todayRoutePayload,
      );
    } else {
      await _client.cancel(eveningCheckId);
    }
  }

  /// Displays an immediate calm botanical test notification.
  Future<void> sendTestReminder() async {
    await ensureInitialized();
    await _client.show(
      id: testReminderId,
      title: 'Leafia reminders are ready',
      body:
          'Your gentle plant care digest is set up to keep your potted garden thriving.',
      notificationDetails: _buildNotificationDetails(),
      payload: todayRoutePayload,
    );
  }

  /// Cancels both recurring care reminders.
  Future<void> cancelAll() async {
    await ensureInitialized();
    await _client.cancel(morningDigestId);
    await _client.cancel(eveningCheckId);
  }

  NotificationDetails _buildNotificationDetails() {
    return const NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelDescription,
        icon: androidSmallIconName,
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: false,
        presentSound: true,
        presentBanner: true,
        presentList: true,
      ),
      macOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: false,
        presentSound: true,
        presentBanner: true,
        presentList: true,
      ),
    );
  }

  static String _pluralizeTask(int count) {
    return count == 1 ? '1 plant care task' : '$count plant care tasks';
  }
}
