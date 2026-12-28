import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:leafia/core/services/adaptive_watering_scheduler.dart';
import 'package:leafia/data/db/daos/care_dao.dart';

/// Immutable snapshot pushed to Android's native **Due Today** home-screen
/// AppWidget (`LeafiaDueTodayWidgetProvider`).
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

/// Platform bridge synchronizing Leafia's Today queue with Android's native
/// home-screen AppWidget (`com.leafia.leafia/home_widget`).
class HomeWidgetService {
  HomeWidgetService({
    MethodChannel? channel,
    this.forceSupportedForTest,
  }) : _channel = channel ?? const MethodChannel(channelName);

  static const String channelName = 'com.leafia.leafia/home_widget';
  static const String updateMethod = 'updateDueTodayWidget';
  static const String consumeRouteMethod = 'consumePendingWidgetRoute';

  final MethodChannel _channel;
  final bool? forceSupportedForTest;

  bool get _isSupportedPlatform {
    if (forceSupportedForTest != null) return forceSupportedForTest!;
    return !kIsWeb && Platform.isAndroid;
  }

  /// Pushes [snapshot] to the Android home-screen widget and triggers a refresh.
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

  /// Returns and clears any pending route triggered by tapping the Android
  /// home-screen widget (e.g., `'/today'`).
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
