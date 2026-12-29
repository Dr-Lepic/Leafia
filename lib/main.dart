import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:leafia/app/router.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/core/services/adaptive_watering_scheduler.dart';
import 'package:leafia/core/services/home_widget_service.dart';
import 'package:leafia/core/services/notification_service.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/db/daos/care_dao.dart';
import 'package:leafia/data/db/daos/plants_dao.dart';
import 'package:leafia/data/providers/database_providers.dart';
import 'package:leafia/data/providers/settings_providers.dart';
import 'package:leafia/data/providers/update_providers.dart';
import 'package:leafia/features/updates/widgets/update_available_sheet.dart';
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
      unawaited(_checkForUpdatesOnStartup());
    });
  }

  Future<void> _checkForUpdatesOnStartup() async {
    if (!ref.read(autoUpdateCheckEnabledProvider)) return;
    try {
      await ref.read(appUpdateProvider.notifier).checkOnStartup();
    } catch (_) {
      // Offline-first: startup update checks stay completely silent on errors.
    }
  }

  void _presentStartupUpdateSheet() {
    if (!mounted) return;
    final release = ref.read(appUpdateProvider).availableRelease;
    if (release == null) return;
    final navigatorContext =
        ref.read(routerProvider).routerDelegate.navigatorKey.currentContext;
    if (navigatorContext == null || !navigatorContext.mounted) return;
    unawaited(showUpdateAvailableSheet(navigatorContext, release: release));
  }

  void _handleNotificationPayload(String? payload) {
    if (!mounted) return;
    if (payload == NotificationService.todayRoutePayload) {
      ref.read(routerProvider).go('/today');
    }
  }

  void _navigateWidgetRoute(String route) {
    if (!mounted) return;
    final router = ref.read(routerProvider);
    if (route.startsWith('/plants/') || route.startsWith('/tools/')) {
      router.push(route);
    } else {
      router.go(route);
    }
  }

  Future<void> _wireNotificationDeepLinks() async {
    try {
      final widgetService = ref.read(homeWidgetServiceProvider);
      widgetService.setRouteHandler(_navigateWidgetRoute);
      final widgetRoute = await widgetService.consumePendingWidgetRoute();
      if (mounted && widgetRoute != null) {
        _navigateWidgetRoute(widgetRoute);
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
    List<Propagation>? cuttings,
    List<PlantSummary>? plants,
    SeasonalRhythm? rhythm,
  }) {
    final now = ref.read(todayClockProvider)();
    final resolvedDue =
        dueTasks ??
        ref.read(allDueSchedulesStreamProvider).asData?.value ??
        const <DueCareTask>[];
    final resolvedCompleted =
        completedCount ??
        ref.read(completedTodayStreamProvider).asData?.value.length ??
        0;
    final resolvedCuttings =
        cuttings ??
        ref.read(propagationsStreamProvider).asData?.value ??
        const <Propagation>[];
    final resolvedPlants =
        plants ??
        ref.read(plantSummariesStreamProvider).asData?.value ??
        const <PlantSummary>[];
    final resolvedRhythm =
        rhythm ??
        ref.read(seasonalRhythmProvider).asData?.value ??
        SeasonalRhythm.springFall;
    final weather = ref.read(todayWeatherProvider);

    final bundle = HomeWidgetBundleSnapshot(
      dueToday: HomeWidgetSnapshot.fromTodayQueue(
        dueTasks: resolvedDue,
        completedTodayCount: resolvedCompleted,
        now: now,
      ),
      propagation: PropagationWidgetSnapshot.fromCuttings(
        activeCuttings: resolvedCuttings,
        now: now,
      ),
      spotlight: SpotlightPlantWidgetSnapshot.fromCollection(
        dueTasks: resolvedDue,
        plants: resolvedPlants,
        now: now,
      ),
      daylight: DaylightWidgetSnapshot.fromContext(
        weather: weather,
        rhythm: resolvedRhythm,
      ),
    );
    unawaited(
      ref.read(homeWidgetServiceProvider).syncAllHomeWidgets(bundle),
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

    ref.listen<AsyncValue<List<Propagation>>>(
      propagationsStreamProvider,
      (previous, next) {
        final cuttings = next.asData?.value;
        if (cuttings == null) return;
        _syncHomeWidget(cuttings: cuttings);
      },
    );

    ref.listen<AsyncValue<List<PlantSummary>>>(
      plantSummariesStreamProvider,
      (previous, next) {
        final plants = next.asData?.value;
        if (plants == null) return;
        _syncHomeWidget(plants: plants);
      },
    );

    ref.listen<AsyncValue<SeasonalRhythm>>(
      seasonalRhythmProvider,
      (previous, next) {
        final rhythm = next.asData?.value;
        if (rhythm == null) return;
        _syncHomeWidget(rhythm: rhythm);
      },
    );

    ref.listen<int>(appUpdateProvider.select((state) => state.promptNonce), (
      previous,
      next,
    ) {
      if (next > (previous ?? 0)) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _presentStartupUpdateSheet();
        });
      }
    });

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
