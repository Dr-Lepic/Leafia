import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:leafia/core/services/photo_storage_service.dart';
import 'package:leafia/core/services/weather_daylight_service.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/db/daos/care_dao.dart';
import 'package:leafia/data/db/daos/health_diagnoses_dao.dart';
import 'package:leafia/data/db/daos/plants_dao.dart';
import 'package:leafia/data/db/daos/propagations_dao.dart';
import 'package:leafia/data/db/daos/recipes_dao.dart';
import 'package:leafia/data/db/daos/spaces_dao.dart';
import 'package:leafia/data/db/daos/wishlist_dao.dart';
import 'package:leafia/data/providers/settings_providers.dart';

/// Singleton Drift SQLite database instance.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final photoStorageServiceProvider = Provider<PhotoStorageService>((ref) {
  return PhotoStorageService();
});

final spacesDaoProvider = Provider<SpacesDao>((ref) {
  return ref.watch(appDatabaseProvider).spacesDao;
});

final plantsDaoProvider = Provider<PlantsDao>((ref) {
  return ref.watch(appDatabaseProvider).plantsDao;
});

final careDaoProvider = Provider<CareDao>((ref) {
  return ref.watch(appDatabaseProvider).careDao;
});

final recipesDaoProvider = Provider<RecipesDao>((ref) {
  return ref.watch(appDatabaseProvider).recipesDao;
});

final propagationsDaoProvider = Provider<PropagationsDao>((ref) {
  return ref.watch(appDatabaseProvider).propagationsDao;
});

final wishlistDaoProvider = Provider<WishlistDao>((ref) {
  return ref.watch(appDatabaseProvider).wishlistDao;
});

final healthDiagnosesDaoProvider = Provider<HealthDiagnosesDao>((ref) {
  return ref.watch(appDatabaseProvider).healthDiagnosesDao;
});

/// Injectable clock for Today Dashboard & deterministic widget testing.
final todayClockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Offline-safe weather & daylight context (backed by Open-Meteo in Milestone 5).
class TodayWeatherContext {
  const TodayWeatherContext({
    required this.temperatureC,
    required this.humidityPercent,
    required this.sunrise,
    required this.sunset,
  });

  final int temperatureC;
  final int humidityPercent;
  final DateTime sunrise;
  final DateTime sunset;
}

final todayWeatherProvider = Provider<TodayWeatherContext>((ref) {
  final snapshot = ref.watch(weatherSnapshotProvider).asData?.value;
  if (snapshot != null) {
    return TodayWeatherContext(
      temperatureC: snapshot.temperatureC,
      humidityPercent: snapshot.humidityPercent,
      sunrise: snapshot.sunrise,
      sunset: snapshot.sunset,
    );
  }

  final now = ref.watch(todayClockProvider)();
  return TodayWeatherContext(
    temperatureC: WeatherDaylightService.defaultTemperatureC,
    humidityPercent: WeatherDaylightService.defaultHumidityPercent,
    sunrise: DateTime(now.year, now.month, now.day, 6, 0),
    sunset: DateTime(now.year, now.month, now.day, 18, 0),
  );
});

/// Selected space filter (`null` = All Spaces) for Today Dashboard.
class SelectedSpaceFilterNotifier extends Notifier<int?> {
  @override
  int? build() => null;

  void selectSpace(int? spaceId) {
    state = spaceId;
  }
}

final selectedSpaceFilterProvider =
    NotifierProvider<SelectedSpaceFilterNotifier, int?>(
      SelectedSpaceFilterNotifier.new,
    );

/// Selected space filter (`null` = All Spaces) for My Plants grid.
class MyPlantsSpaceFilterNotifier extends Notifier<int?> {
  @override
  int? build() => null;

  void toggleSpace(int spaceId) {
    state = state == spaceId ? null : spaceId;
  }

  void clear() {
    state = null;
  }
}

final myPlantsSpaceFilterProvider =
    NotifierProvider<MyPlantsSpaceFilterNotifier, int?>(
      MyPlantsSpaceFilterNotifier.new,
    );

/// Live search query for My Plants grid.
class MyPlantsSearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  void setQuery(String query) {
    state = query;
  }

  void clear() {
    state = '';
  }
}

final myPlantsSearchQueryProvider =
    NotifierProvider<MyPlantsSearchQueryNotifier, String>(
      MyPlantsSearchQueryNotifier.new,
    );

/// Filter pill selection for the Propagation Station tab.
enum PropagationFilter { all, inWater, inMossOrPerlite, rooted }

class PropagationFilterNotifier extends Notifier<PropagationFilter> {
  @override
  PropagationFilter build() => PropagationFilter.all;

  void select(PropagationFilter filter) {
    state = filter;
  }
}

final propagationFilterProvider =
    NotifierProvider<PropagationFilterNotifier, PropagationFilter>(
      PropagationFilterNotifier.new,
    );

/// Segmented tab selection for the Recipes & Nutrition screen.
enum RecipesTab { soilMixes, fertilizers }

class RecipesTabNotifier extends Notifier<RecipesTab> {
  @override
  RecipesTab build() => RecipesTab.soilMixes;

  void select(RecipesTab tab) {
    state = tab;
  }
}

final recipesTabProvider = NotifierProvider<RecipesTabNotifier, RecipesTab>(
  RecipesTabNotifier.new,
);

/// In-memory map of `logId -> CareUndoSnapshot` for lossless undo from Today UI.
class TodayUndoStoreNotifier extends Notifier<Map<int, CareUndoSnapshot>> {
  @override
  Map<int, CareUndoSnapshot> build() => const {};

  void record(CareUndoSnapshot snapshot) {
    state = {...state, snapshot.logId: snapshot};
  }

  void recordAll(Iterable<CareUndoSnapshot> snapshots) {
    final next = Map<int, CareUndoSnapshot>.of(state);
    for (final snapshot in snapshots) {
      next[snapshot.logId] = snapshot;
    }
    state = next;
  }

  CareUndoSnapshot? take(int logId) {
    final existing = state[logId];
    if (existing == null) return null;
    final next = Map<int, CareUndoSnapshot>.of(state)..remove(logId);
    state = next;
    return existing;
  }
}

final todayUndoStoreProvider =
    NotifierProvider<TodayUndoStoreNotifier, Map<int, CareUndoSnapshot>>(
      TodayUndoStoreNotifier.new,
    );

final spacesStreamProvider = StreamProvider<List<Space>>((ref) {
  return ref.watch(spacesDaoProvider).watchAllSpaces();
});

final spacesWithCountsStreamProvider =
    StreamProvider<List<SpaceWithPlantCount>>((ref) {
      return ref.watch(spacesDaoProvider).watchSpacesWithCounts();
    });

final plantsStreamProvider = StreamProvider<List<Plant>>((ref) {
  return ref.watch(plantsDaoProvider).watchAllPlants();
});

final plantSummariesStreamProvider = StreamProvider<List<PlantSummary>>((ref) {
  return ref.watch(plantsDaoProvider).watchPlantSummaries();
});

final plantPassportStreamProvider =
    StreamProvider.family<PlantPassportData?, int>((ref, plantId) {
      return ref.watch(plantsDaoProvider).watchPlantPassport(plantId);
    });

/// All active due care schedules across every space (drives progress ring & batch banner).
final allDueSchedulesStreamProvider = StreamProvider<List<DueCareTask>>((ref) {
  final now = ref.watch(todayClockProvider)();
  return ref.watch(careDaoProvider).watchDueSchedules(asOf: now);
});

/// Active due care schedules filtered by [selectedSpaceFilterProvider].
final dueSchedulesStreamProvider = StreamProvider<List<DueCareTask>>((ref) {
  final spaceId = ref.watch(selectedSpaceFilterProvider);
  final now = ref.watch(todayClockProvider)();
  return ref
      .watch(careDaoProvider)
      .watchDueSchedules(spaceId: spaceId, asOf: now);
});

/// Care logs completed today across all spaces.
final completedTodayStreamProvider = StreamProvider<List<CompletedCareLogItem>>(
  (ref) {
    final now = ref.watch(todayClockProvider)();
    return ref.watch(careDaoProvider).watchCompletedLogsForDay(now);
  },
);

final soilMixesStreamProvider = StreamProvider<List<SoilMixWithIngredients>>((
  ref,
) {
  return ref.watch(recipesDaoProvider).watchSoilMixesWithIngredients();
});

final fertilizersStreamProvider = StreamProvider<List<Fertilizer>>((ref) {
  return ref.watch(recipesDaoProvider).watchAllFertilizers();
});

final fertilizerSummariesStreamProvider =
    StreamProvider<List<FertilizerSummary>>((ref) {
      return ref.watch(recipesDaoProvider).watchFertilizerSummaries();
    });

final recentFeedingLogsStreamProvider = StreamProvider<List<FeedingLogEntry>>((
  ref,
) {
  return ref
      .watch(recipesDaoProvider)
      .watchRecentFeedingLogEntries(limit: 20);
});

final propagationsStreamProvider = StreamProvider<List<Propagation>>((ref) {
  return ref.watch(propagationsDaoProvider).watchActivePropagations();
});

final allPropagationsStreamProvider = StreamProvider<List<Propagation>>((ref) {
  return ref.watch(propagationsDaoProvider).watchAllPropagations();
});

final wishlistItemsWithSpaceStreamProvider =
    StreamProvider<List<WishlistItemWithSpace>>((ref) {
      return ref.watch(wishlistDaoProvider).watchWishlistItemsWithSpace();
    });

final wishlistSpeciesKeysStreamProvider = StreamProvider<Set<String>>((ref) {
  return ref.watch(wishlistDaoProvider).watchWishlistSpeciesKeys();
});
