import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:leafia/app/router.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/core/services/home_widget_service.dart';
import 'package:leafia/core/services/notification_service.dart';
import 'package:leafia/data/db/daos/care_dao.dart';
import 'package:leafia/data/providers/database_providers.dart';
import 'package:leafia/data/providers/settings_providers.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Cap decoded image memory for smooth scrolling across large photo libraries.
  final imageCache = PaintingBinding.instance.imageCache;
  imageCache.maximumSize = 150;
  imageCache.maximumSizeBytes = 80 << 20;
  runApp(const ProviderScope(child: LeafiaApp()));
}

class LeafiaApp extends ConsumerStatefulWidget {
  const LeafiaApp({super.key});

  @override
  ConsumerState<LeafiaApp> createState() => _LeafiaAppState();
}

class _LeafiaAppState extends ConsumerState<LeafiaApp> {
  bool _notificationsWired = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _notificationsWired) return;
      _notificationsWired = true;
      unawaited(_wireNotificationDeepLinks());
    });
  }

  void _handleNotificationPayload(String? payload) {
    if (!mounted) return;
    if (payload == NotificationService.todayRoutePayload) {
      ref.read(routerProvider).go('/today');
    }
  }

  Future<void> _wireNotificationDeepLinks() async {
    try {
      final widgetRoute = await ref
          .read(homeWidgetServiceProvider)
          .consumePendingWidgetRoute();
      if (mounted && widgetRoute != null) {
        ref.read(routerProvider).go(widgetRoute);
      }
    } catch (_) {
      // Safe no-op on non-Android platforms or headless tests.
    }

    try {
      final service = ref.read(notificationServiceProvider);
      await service.ensureInitialized(
        onNotificationTap: _handleNotificationPayload,
      );
      final launchPayload = await service.getLaunchNotificationPayload();
      if (!mounted) return;
      _handleNotificationPayload(launchPayload);
    } catch (_) {
      // Safe no-op in headless/unsupported platforms without notification plugin.
    }
  }

  void _syncHomeWidget({
    List<DueCareTask>? dueTasks,
    int? completedCount,
  }) {
    final resolvedDue =
        dueTasks ??
        ref.read(allDueSchedulesStreamProvider).asData?.value ??
        const <DueCareTask>[];
    final resolvedCompleted =
        completedCount ??
        ref.read(completedTodayStreamProvider).asData?.value.length ??
        0;
    final snapshot = HomeWidgetSnapshot.fromTodayQueue(
      dueTasks: resolvedDue,
      completedTodayCount: resolvedCompleted,
      now: ref.read(todayClockProvider)(),
    );
    unawaited(
      ref.read(homeWidgetServiceProvider).syncDueTodayWidget(snapshot),
    );
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);
    final themeMode =
        ref.watch(themeModeProvider).asData?.value ?? ThemeMode.system;

    ref.listen<AsyncValue<List<DueCareTask>>>(allDueSchedulesStreamProvider, (
      previous,
      next,
    ) {
      final dueTasks = next.asData?.value;
      if (dueTasks == null) return;
      unawaited(
        ref
            .read(notificationPrefsProvider.notifier)
            .syncRemindersForDueTasks(dueTasks),
      );
      _syncHomeWidget(dueTasks: dueTasks);
    });

    ref.listen<AsyncValue<List<CompletedCareLogItem>>>(
      completedTodayStreamProvider,
      (previous, next) {
        final completed = next.asData?.value;
        if (completed == null) return;
        _syncHomeWidget(completedCount: completed.length);
      },
    );

    return MaterialApp.router(
      title: 'Leafia',
      debugShowCheckedModeBanner: false,
      theme: LeafiaTheme.light(),
      darkTheme: LeafiaTheme.dark(),
      themeMode: themeMode,
      routerConfig: router,
    );
  }
}
