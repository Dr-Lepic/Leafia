import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:leafia/core/services/adaptive_watering_scheduler.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/db/daos/care_dao.dart';
import 'package:leafia/data/db/daos/plants_dao.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:leafia/data/providers/database_providers.dart';

/// Immutable snapshot pushed to Android's native **Due Today** & **Compact Due**
/// home-screen AppWidgets (`LeafiaDueTodayWidgetProvider` &
/// `LeafiaCompactDueWidgetProvider`).
@immutable
class HomeWidgetSnapshot {
  const HomeWidgetSnapshot({
    required this.dueCount,
    required this.overdueCount,
    required this.completedTodayCount,
    required this.totalTodayCount,
    required this.badgeLabel,
    required this.headline,
    required this.subtitle,
    required this.progressLabel,
  });

  /// Builds a concise, scannable widget snapshot from Leafia's live Today queue.
  factory HomeWidgetSnapshot.fromTodayQueue({
    required List<DueCareTask> dueTasks,
    required int completedTodayCount,
    required DateTime now,
  }) {
    final todayStart = AdaptiveWateringScheduler.dateOnly(now);
    final overdueCount = dueTasks.where((task) {
      return AdaptiveWateringScheduler.dateOnly(
        task.schedule.nextDueAt,
      ).isBefore(todayStart);
    }).length;
    final dueCount = dueTasks.length;
    final totalTodayCount = dueCount + completedTodayCount;

    final String badgeLabel;
    final String headline;
    final String subtitle;
    final String progressLabel;

    if (dueCount > 0) {
      badgeLabel = overdueCount > 0
          ? '$overdueCount overdue'
          : '$dueCount due';
      headline = dueCount == 1
          ? '1 plant needs care'
          : '$dueCount plants need care';
      final next = dueTasks.first;
      subtitle =
          'Next: ${next.plant.nickname} · ${next.schedule.taskType.displayName}';
      progressLabel = '$completedTodayCount of $totalTodayCount tasks done';
    } else if (completedTodayCount > 0) {
      badgeLabel = 'All done';
      headline = 'All caught up!';
      subtitle = 'Every potted plant in your queue is tended.';
      progressLabel = '$completedTodayCount of $totalTodayCount tasks done';
    } else {
      badgeLabel = '0 due';
      headline = 'Your conservatory is quiet';
      subtitle = 'Tap to open Leafia Today';
      progressLabel = 'Offline · Local care tracker';
    }

    return HomeWidgetSnapshot(
      dueCount: dueCount,
      overdueCount: overdueCount,
      completedTodayCount: completedTodayCount,
      totalTodayCount: totalTodayCount,
      badgeLabel: badgeLabel,
      headline: headline,
      subtitle: subtitle,
      progressLabel: progressLabel,
    );
  }

  final int dueCount;
  final int overdueCount;
  final int completedTodayCount;
  final int totalTodayCount;
  final String badgeLabel;
  final String headline;
  final String subtitle;
  final String progressLabel;

  Map<String, Object> toMap() => <String, Object>{
    'dueCount': dueCount,
    'overdueCount': overdueCount,
    'completedTodayCount': completedTodayCount,
    'totalTodayCount': totalTodayCount,
    'badgeLabel': badgeLabel,
    'headline': headline,
    'subtitle': subtitle,
    'progressLabel': progressLabel,
  };
}

/// Snapshot for Android's **Propagation Station Pulse** (`4×2`) widget.
@immutable
class PropagationWidgetSnapshot {
  const PropagationWidgetSnapshot({
    required this.activeCount,
    required this.waterRefreshDueCount,
    required this.rootedCount,
    required this.badgeLabel,
    required this.headline,
    required this.subtitle,
    required this.footerLabel,
  });

  factory PropagationWidgetSnapshot.fromCuttings({
    required List<Propagation> activeCuttings,
    required DateTime now,
  }) {
    final today = AdaptiveWateringScheduler.dateOnly(now);
    final refreshDue = activeCuttings.where((c) {
      if (c.medium != PropagationMedium.water ||
          c.stage == PropagationStage.potted) {
        return false;
      }
      final next = c.nextWaterRefreshAt;
      if (next == null) return true;
      return !AdaptiveWateringScheduler.dateOnly(next).isAfter(today);
    }).toList();
    final rootedCount = activeCuttings
        .where((c) => c.stage == PropagationStage.rooted)
        .length;
    final activeCount = activeCuttings.length;

    if (activeCount == 0) {
      return const PropagationWidgetSnapshot(
        activeCount: 0,
        waterRefreshDueCount: 0,
        rootedCount: 0,
        badgeLabel: '0 active',
        headline: 'No active cuttings yet',
        subtitle: 'Tap to start a cutting in water or moss',
        footerLabel: 'Water tubes · Moss · Perlite',
      );
    }

    final badgeLabel = refreshDue.isNotEmpty
        ? '${refreshDue.length} refresh due'
        : rootedCount > 0
        ? '$rootedCount ready'
        : '$activeCount active';
    final headline = activeCount == 1
        ? '1 active cutting'
        : '$activeCount active cuttings';
    final String subtitle;
    if (refreshDue.isNotEmpty) {
      subtitle = 'Refresh water: ${refreshDue.first.name}';
    } else if (rootedCount > 0) {
      final rooted = activeCuttings.firstWhere(
        (c) => c.stage == PropagationStage.rooted,
      );
      subtitle = 'Ready to pot: ${rooted.name}';
    } else {
      final first = activeCuttings.first;
      subtitle = '${first.name} · ${first.stage.displayName}';
    }

    final footerParts = <String>[];
    if (rootedCount > 0) footerParts.add('$rootedCount rooted');
    if (refreshDue.isNotEmpty) {
      footerParts.add('${refreshDue.length} water refresh');
    }
    final footerLabel = footerParts.isNotEmpty
        ? footerParts.join(' · ')
        : 'All water tubes fresh';

    return PropagationWidgetSnapshot(
      activeCount: activeCount,
      waterRefreshDueCount: refreshDue.length,
      rootedCount: rootedCount,
      badgeLabel: badgeLabel,
      headline: headline,
      subtitle: subtitle,
      footerLabel: footerLabel,
    );
  }

  final int activeCount;
  final int waterRefreshDueCount;
  final int rootedCount;
  final String badgeLabel;
  final String headline;
  final String subtitle;
  final String footerLabel;

  Map<String, Object> toMap() => <String, Object>{
    'activeCount': activeCount,
    'waterRefreshDueCount': waterRefreshDueCount,
    'rootedCount': rootedCount,
    'badgeLabel': badgeLabel,
    'headline': headline,
    'subtitle': subtitle,
    'footerLabel': footerLabel,
  };
}

/// Snapshot for Android's **Spotlight Plant Card** (`2×2`) widget.
@immutable
class SpotlightPlantWidgetSnapshot {
  const SpotlightPlantWidgetSnapshot({
    required this.plantId,
    required this.statusLabel,
    required this.plantName,
    required this.subtitle,
    required this.countdownLabel,
    required this.route,
  });

  factory SpotlightPlantWidgetSnapshot.fromCollection({
    required List<DueCareTask> dueTasks,
    required List<PlantSummary> plants,
    required DateTime now,
  }) {
    final today = AdaptiveWateringScheduler.dateOnly(now);

    if (dueTasks.isNotEmpty) {
      final due = dueTasks.first;
      final dueDay = AdaptiveWateringScheduler.dateOnly(due.schedule.nextDueAt);
      final diffDays = dueDay.difference(today).inDays;
      final countdown = diffDays < 0
          ? 'Overdue ${-diffDays}d'
          : 'Due today · ${due.schedule.taskType.displayName}';
      return SpotlightPlantWidgetSnapshot(
        plantId: due.plant.id,
        statusLabel: due.plant.status.displayName,
        plantName: due.plant.nickname,
        subtitle: due.space.name,
        countdownLabel: countdown,
        route: '/plants/${due.plant.id}',
      );
    }

    if (plants.isNotEmpty) {
      final first = plants.first;
      final nextWater = first.nextWaterSchedule?.nextDueAt;
      final String countdown;
      if (nextWater == null) {
        countdown = 'No schedule';
      } else {
        final diffDays = AdaptiveWateringScheduler.dateOnly(
          nextWater,
        ).difference(today).inDays;
        if (diffDays <= 0) {
          countdown = 'Water today';
        } else if (diffDays == 1) {
          countdown = 'Water in 1d';
        } else {
          countdown = 'Water in ${diffDays}d';
        }
      }
      return SpotlightPlantWidgetSnapshot(
        plantId: first.plant.id,
        statusLabel: first.plant.status.displayName,
        plantName: first.plant.nickname,
        subtitle: first.space.name,
        countdownLabel: countdown,
        route: '/plants/${first.plant.id}',
      );
    }

    return const SpotlightPlantWidgetSnapshot(
      plantId: null,
      statusLabel: 'Spotlight',
      plantName: 'Add a Plant',
      subtitle: 'Tap to open My Plants',
      countdownLabel: 'No schedule',
      route: '/plants',
    );
  }

  final int? plantId;
  final String statusLabel;
  final String plantName;
  final String subtitle;
  final String countdownLabel;
  final String route;

  Map<String, Object> toMap() => <String, Object>{
    'statusLabel': statusLabel,
    'plantName': plantName,
    'subtitle': subtitle,
    'countdownLabel': countdownLabel,
    'route': route,
  };
}

/// Snapshot for Android's **Daylight & Weather Strip** (`4×1`) widget.
@immutable
class DaylightWidgetSnapshot {
  const DaylightWidgetSnapshot({
    required this.daylightWindow,
    required this.weatherLine,
    required this.rhythmLabel,
  });

  factory DaylightWidgetSnapshot.fromContext({
    required TodayWeatherContext weather,
    required SeasonalRhythm rhythm,
  }) {
    String fmt(DateTime t) {
      final hh = t.hour.toString().padLeft(2, '0');
      final mm = t.minute.toString().padLeft(2, '0');
      return '$hh:$mm';
    }

    final rhythmLabel = switch (rhythm) {
      SeasonalRhythm.summer => 'Summer',
      SeasonalRhythm.springFall => 'Spring–Fall',
      SeasonalRhythm.monsoonWinter => 'Monsoon–Winter',
    };

    return DaylightWidgetSnapshot(
      daylightWindow:
          '${fmt(weather.sunrise)} – ${fmt(weather.sunset)} Daylight',
      weatherLine: '${weather.temperatureC}°C · ${weather.humidityPercent}% humidity',
      rhythmLabel: rhythmLabel,
    );
  }

  final String daylightWindow;
  final String weatherLine;
  final String rhythmLabel;

  Map<String, Object> toMap() => <String, Object>{
    'daylightWindow': daylightWindow,
    'weatherLine': weatherLine,
    'rhythmLabel': rhythmLabel,
  };
}

/// Combined payload synchronizing all 6 Leafia Android home-screen widgets
/// atomically in a single MethodChannel call.
@immutable
class HomeWidgetBundleSnapshot {
  const HomeWidgetBundleSnapshot({
    required this.dueToday,
    required this.propagation,
    required this.spotlight,
    required this.daylight,
  });

  final HomeWidgetSnapshot dueToday;
  final PropagationWidgetSnapshot propagation;
  final SpotlightPlantWidgetSnapshot spotlight;
  final DaylightWidgetSnapshot daylight;

  Map<String, Object> toMap() => <String, Object>{
    'dueToday': dueToday.toMap(),
    'propagation': propagation.toMap(),
    'spotlight': spotlight.toMap(),
    'daylight': daylight.toMap(),
  };
}

/// Platform bridge synchronizing Leafia's local data with Android's 6 native
/// home-screen AppWidgets (`com.leafia.leafia/home_widget`).
class HomeWidgetService {
  HomeWidgetService({
    MethodChannel? channel,
    this.forceSupportedForTest,
  }) : _channel = channel ?? const MethodChannel(channelName);

  static const String channelName = 'com.leafia.leafia/home_widget';
  static const String updateMethod = 'updateDueTodayWidget';
  static const String updateAllMethod = 'updateAllHomeWidgets';
  static const String consumeRouteMethod = 'consumePendingWidgetRoute';
  static const String onWidgetRouteMethod = 'onWidgetRoute';

  final MethodChannel _channel;
  final bool? forceSupportedForTest;

  bool get _isSupportedPlatform {
    if (forceSupportedForTest != null) return forceSupportedForTest!;
    return !kIsWeb && Platform.isAndroid;
  }

  /// Registers a callback for warm-launch Android home-screen widget taps.
  void setRouteHandler(void Function(String route)? onRoute) {
    if (!_isSupportedPlatform) return;
    if (onRoute == null) {
      _channel.setMethodCallHandler(null);
      return;
    }
    _channel.setMethodCallHandler((call) async {
      if (call.method == onWidgetRouteMethod) {
        final route = call.arguments as String?;
        if (route != null && route.trim().isNotEmpty) {
          onRoute(route.trim());
        }
      }
    });
  }

  /// Pushes [snapshot] to the Due Today widget and triggers a refresh.
  Future<bool> syncDueTodayWidget(HomeWidgetSnapshot snapshot) async {
    if (!_isSupportedPlatform) return false;
    try {
      final updated = await _channel.invokeMethod<bool>(
        updateMethod,
        snapshot.toMap(),
      );
      return updated == true;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Pushes [bundle] atomically to all 6 Android home-screen widgets.
  Future<bool> syncAllHomeWidgets(HomeWidgetBundleSnapshot bundle) async {
    if (!_isSupportedPlatform) return false;
    try {
      final updated = await _channel.invokeMethod<bool>(
        updateAllMethod,
        bundle.toMap(),
      );
      return updated == true;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Returns and clears any pending cold-launch route triggered by tapping an
  /// Android home-screen widget (e.g., `'/today'`, `'/propagate'`, `'/plants/3'`).
  Future<String?> consumePendingWidgetRoute() async {
    if (!_isSupportedPlatform) return null;
    try {
      final route = await _channel.invokeMethod<String>(consumeRouteMethod);
      if (route == null || route.trim().isEmpty) return null;
      return route.trim();
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }
}
