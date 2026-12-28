import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:leafia/core/services/adaptive_watering_scheduler.dart';
import 'package:leafia/core/services/backup_service.dart';
import 'package:leafia/core/services/home_widget_service.dart';
import 'package:leafia/core/services/notification_service.dart';
import 'package:leafia/core/services/weather_daylight_service.dart';
import 'package:leafia/data/db/daos/care_dao.dart';
import 'package:leafia/data/providers/database_providers.dart';
import 'package:leafia/features/plant_passport/widgets/plant_photo_box.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Injectable file picker callback for importing a local ZIP backup.
typedef BackupFilePicker = Future<File?> Function();

/// Play Store–compliant local notifications service (strictly inexact alarms).
final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService(clock: ref.watch(todayClockProvider));
});

/// Native Android home-screen "Due Today" AppWidget bridge.
final homeWidgetServiceProvider = Provider<HomeWidgetService>((ref) {
  return HomeWidgetService();
});

/// Offline-safe Open-Meteo weather & astronomical daylight service.
final weatherDaylightServiceProvider = Provider<WeatherDaylightService>((ref) {
  final service = WeatherDaylightService(clock: ref.watch(todayClockProvider));
  ref.onDispose(service.dispose);
  return service;
});

/// Local ZIP backup & restore service for SQLite + `leafia_photos/`.
final backupServiceProvider = Provider<BackupService>((ref) {
  return BackupService(clock: ref.watch(todayClockProvider));
});

/// Injectable ZIP file picker backed by `file_selector` in production.
final backupZipFilePickerProvider = Provider<BackupFilePicker>((ref) {
  return () async {
    const zipGroup = XTypeGroup(
      label: 'Leafia Backup',
      extensions: <String>['zip'],
    );
    final xFile = await openFile(
      acceptedTypeGroups: const <XTypeGroup>[zipGroup],
    );
    if (xFile == null || xFile.path.isEmpty) {
      return null;
    }
    return File(xFile.path);
  };
});

/// Manages daily reminder preferences and Play Store–compliant permission
/// requests (never requests OS permissions on load).
class NotificationPrefsNotifier extends AsyncNotifier<NotificationPreferences> {
  @override
  Future<NotificationPreferences> build() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return NotificationPreferences.loadFromPrefs(prefs);
    } catch (_) {
      return const NotificationPreferences();
    }
  }

  /// Toggles the Morning Digest reminder.
  ///
  /// When enabling, requests OS notification permissions explicitly on user
  /// interaction; returns `false` and keeps the toggle off if denied.
  Future<bool> setMorningDigestEnabled(bool enabled) async {
    final current = await _currentPrefs();
    if (enabled) {
      final granted = await ref
          .read(notificationServiceProvider)
          .requestPermissionsOnInteraction();
      if (!granted) {
        final keptOff = current.copyWith(morningDigestEnabled: false);
        await _persist(keptOff);
        state = AsyncData(keptOff);
        return false;
      }
    }

    final next = current.copyWith(morningDigestEnabled: enabled);
    await _persist(next);
    state = AsyncData(next);
    await _syncReminders(next);
    return true;
  }

  /// Updates the Morning Digest wall-clock time and reschedules if enabled.
  Future<void> setMorningTime(int hour, int minute) async {
    final current = await _currentPrefs();
    final next = current.copyWith(morningHour: hour, morningMinute: minute);
    await _persist(next);
    state = AsyncData(next);
    if (next.morningDigestEnabled) {
      await _syncReminders(next);
    }
  }

  /// Toggles the optional Evening Check-in reminder.
  ///
  /// When enabling, requests OS notification permissions explicitly on user
  /// interaction; returns `false` and keeps the toggle off if denied.
  Future<bool> setEveningCheckEnabled(bool enabled) async {
    final current = await _currentPrefs();
    if (enabled) {
      final granted = await ref
          .read(notificationServiceProvider)
          .requestPermissionsOnInteraction();
      if (!granted) {
        final keptOff = current.copyWith(eveningCheckEnabled: false);
        await _persist(keptOff);
        state = AsyncData(keptOff);
        return false;
      }
    }

    final next = current.copyWith(eveningCheckEnabled: enabled);
    await _persist(next);
    state = AsyncData(next);
    await _syncReminders(next);
    return true;
  }

  /// Updates the Evening Check-in wall-clock time and reschedules if enabled.
  Future<void> setEveningTime(int hour, int minute) async {
    final current = await _currentPrefs();
    final next = current.copyWith(eveningHour: hour, eveningMinute: minute);
    await _persist(next);
    state = AsyncData(next);
    if (next.eveningCheckEnabled) {
      await _syncReminders(next);
    }
  }

  /// Requests permission on interaction and fires an immediate test reminder.
  ///
  /// Returns `true` when sent, or `false` if notification permission was denied.
  Future<bool> sendTestReminder() async {
    final service = ref.read(notificationServiceProvider);
    final granted = await service.requestPermissionsOnInteraction();
    if (!granted) {
      return false;
    }
    await service.sendTestReminder();
    return true;
  }

  /// Reschedules active daily reminders when [dueTasks] change.
  ///
  /// Strictly no-ops when both `morningDigestEnabled` and
  /// `eveningCheckEnabled` are off, and never requests OS notification
  /// permissions.
  Future<void> syncRemindersForDueTasks(List<DueCareTask> dueTasks) async {
    final prefsModel = await _currentPrefs();
    if (!prefsModel.anyEnabled) return;

    final now = ref.read(todayClockProvider)();
    final todayStart = AdaptiveWateringScheduler.dateOnly(now);
    final overdueCount = dueTasks.where((task) {
      return AdaptiveWateringScheduler.dateOnly(
        task.schedule.nextDueAt,
      ).isBefore(todayStart);
    }).length;

    await ref
        .read(notificationServiceProvider)
        .syncReminders(
          prefs: prefsModel,
          dueTodayCount: dueTasks.length,
          overdueCount: overdueCount,
          now: now,
        );
  }

  Future<NotificationPreferences> _currentPrefs() async {
    return state.asData?.value ?? await future;
  }

  Future<void> _persist(NotificationPreferences prefsModel) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefsModel.saveToPrefs(prefs);
    } catch (_) {
      // Avoid crashing in environments without a SharedPreferences channel.
    }
  }

  Future<void> _syncReminders(NotificationPreferences prefsModel) async {
    final now = ref.read(todayClockProvider)();
    final counts = await _readDueCounts(now);
    await ref
        .read(notificationServiceProvider)
        .syncReminders(
          prefs: prefsModel,
          dueTodayCount: counts.dueTodayCount,
          overdueCount: counts.overdueCount,
          now: now,
        );
  }

  Future<({int dueTodayCount, int overdueCount})> _readDueCounts(
    DateTime now,
  ) async {
    try {
      final cachedDue = ref.read(allDueSchedulesStreamProvider).asData?.value;
      final dueTasks =
          cachedDue ??
          await ref.read(careDaoProvider).watchDueSchedules(asOf: now).first;
      final todayStart = AdaptiveWateringScheduler.dateOnly(now);
      final overdueCount = dueTasks.where((task) {
        return AdaptiveWateringScheduler.dateOnly(
          task.schedule.nextDueAt,
        ).isBefore(todayStart);
      }).length;
      return (dueTodayCount: dueTasks.length, overdueCount: overdueCount);
    } catch (_) {
      return (dueTodayCount: 0, overdueCount: 0);
    }
  }
}

final notificationPrefsProvider =
    AsyncNotifierProvider<NotificationPrefsNotifier, NotificationPreferences>(
      NotificationPrefsNotifier.new,
    );

/// Offline-safe weather & daylight snapshot state driving Today & Settings.
class WeatherSnapshotNotifier extends AsyncNotifier<CachedWeatherSnapshot> {
  @override
  Future<CachedWeatherSnapshot> build() async {
    final service = ref.watch(weatherDaylightServiceProvider);
    final now = ref.read(todayClockProvider)();
    return service.getWeatherForToday(now: now);
  }

  /// Saves [location] and forces a weather/daylight refresh (offline-safe).
  Future<CachedWeatherSnapshot> selectLocation(WeatherLocation location) async {
    final service = ref.read(weatherDaylightServiceProvider);
    final now = ref.read(todayClockProvider)();
    await service.saveLocation(location);
    final snapshot = await service.getWeatherForToday(
      now: now,
      forceRefresh: true,
    );
    state = AsyncData(snapshot);
    return snapshot;
  }

  /// Forces an Open-Meteo refresh for the active location (or offline default).
  Future<CachedWeatherSnapshot> refreshWeather() async {
    final service = ref.read(weatherDaylightServiceProvider);
    final now = ref.read(todayClockProvider)();
    final snapshot = await service.getWeatherForToday(
      now: now,
      forceRefresh: true,
    );
    state = AsyncData(snapshot);
    return snapshot;
  }

  /// Clears saved city selection and resets to offline `06:00–18:00` defaults.
  Future<CachedWeatherSnapshot> clearLocation() async {
    final service = ref.read(weatherDaylightServiceProvider);
    final now = ref.read(todayClockProvider)();
    await service.saveLocation(null);
    final snapshot = await service.getWeatherForToday(now: now);
    state = AsyncData(snapshot);
    return snapshot;
  }
}

final weatherSnapshotProvider =
    AsyncNotifierProvider<WeatherSnapshotNotifier, CachedWeatherSnapshot>(
      WeatherSnapshotNotifier.new,
    );

/// Manages local ZIP backup files and safe export/inspect/restore/delete flows.
class LocalBackupsNotifier extends AsyncNotifier<List<LocalBackupEntry>> {
  @override
  Future<List<LocalBackupEntry>> build() async {
    final service = ref.watch(backupServiceProvider);
    return service.listLocalBackups();
  }

  /// Exports a new local ZIP backup of the live SQLite DB and photos.
  Future<BackupExportResult> exportBackup() async {
    final service = ref.read(backupServiceProvider);
    final db = ref.read(appDatabaseProvider);
    final result = await service.exportBackup(db: db);
    state = AsyncData(await service.listLocalBackups());
    return result;
  }

  /// Inspects and validates [zipFile] without modifying live database/photos.
  Future<BackupInspection> inspectBackup(File zipFile) {
    return ref.read(backupServiceProvider).inspectBackup(zipFile);
  }

  /// Safely restores [zipFile]: validates & stages, closes live DB, replaces
  /// SQLite & photos, and invalidates [appDatabaseProvider] so Drift streams
  /// refresh immediately.
  Future<BackupInspection> restoreBackup(File zipFile) async {
    final service = ref.read(backupServiceProvider);
    final inspection = await service.restoreBackup(
      zipFile: zipFile,
      closeCurrentDatabase: () => ref.read(appDatabaseProvider).close(),
      onRestored: () async {
        PlantPhotoBox.clearResolvedCache();
        ref.invalidate(appDatabaseProvider);
      },
    );
    state = AsyncData(await service.listLocalBackups());
    return inspection;
  }

  /// Deletes a local ZIP backup file and refreshes the backups list.
  Future<void> deleteBackup(File zipFile) async {
    final service = ref.read(backupServiceProvider);
    await service.deleteLocalBackup(zipFile);
    state = AsyncData(await service.listLocalBackups());
  }
}

final localBackupsProvider =
    AsyncNotifierProvider<LocalBackupsNotifier, List<LocalBackupEntry>>(
      LocalBackupsNotifier.new,
    );

/// Persists Leafia's visual appearance mode (`system`, `light`, or `dark`).
class ThemeModeNotifier extends AsyncNotifier<ThemeMode> {
  static const String prefsKey = 'leafia_theme_mode';

  @override
  Future<ThemeMode> build() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return parseThemeMode(prefs.getString(prefsKey));
    } catch (_) {
      return ThemeMode.system;
    }
  }

  /// Parses a stored [ThemeMode] enum name with safe fallback to [ThemeMode.system].
  static ThemeMode parseThemeMode(String? raw) {
    if (raw == null || raw.isEmpty) return ThemeMode.system;
    for (final mode in ThemeMode.values) {
      if (mode.name == raw) return mode;
    }
    return ThemeMode.system;
  }

  /// Updates the active [ThemeMode] and persists it locally in [SharedPreferences].
  Future<void> setThemeMode(ThemeMode mode) async {
    state = AsyncData(mode);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(prefsKey, mode.name);
    } catch (_) {
      // Keep in-memory state if SharedPreferences is unavailable.
    }
  }
}

final themeModeProvider = AsyncNotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

/// Persists Leafia's optional seasonal watering rhythm (`summer`, `springFall`,
/// or `monsoonWinter`).
class SeasonalRhythmNotifier extends AsyncNotifier<SeasonalRhythm> {
  static const String prefsKey = 'leafia_seasonal_rhythm';

  @override
  Future<SeasonalRhythm> build() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return SeasonalRhythm.fromName(prefs.getString(prefsKey));
    } catch (_) {
      return SeasonalRhythm.springFall;
    }
  }

  /// Updates the active [SeasonalRhythm] and persists it locally.
  Future<void> setSeasonalRhythm(SeasonalRhythm rhythm) async {
    state = AsyncData(rhythm);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(prefsKey, rhythm.name);
    } catch (_) {
      // Keep in-memory state if SharedPreferences is unavailable.
    }
  }
}

final seasonalRhythmProvider =
    AsyncNotifierProvider<SeasonalRhythmNotifier, SeasonalRhythm>(
      SeasonalRhythmNotifier.new,
    );

/// Tracks whether the user has dismissed (or completed) the compact first-run
/// Today care rhythm tip explaining Hold-to-Water and Still Damp.
class TodayCareTipDismissedNotifier extends AsyncNotifier<bool> {
  static const String prefsKey = 'leafia_today_care_tip_dismissed_v1';

  @override
  Future<bool> build() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(prefsKey) ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Marks the first-run Today care tip as dismissed and persists locally.
  Future<void> dismiss() async {
    if (state.asData?.value == true) return;
    state = const AsyncData(true);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(prefsKey, true);
    } catch (_) {
      // Keep in-memory dismissal if SharedPreferences is unavailable.
    }
  }
}

final todayCareTipDismissedProvider =
    AsyncNotifierProvider<TodayCareTipDismissedNotifier, bool>(
      TodayCareTipDismissedNotifier.new,
    );
