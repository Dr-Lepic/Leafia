import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/db/daos/care_dao.dart';
import 'package:leafia/data/db/daos/plants_dao.dart';
import 'package:leafia/data/db/daos/propagations_dao.dart';
import 'package:leafia/data/db/daos/recipes_dao.dart';
import 'package:leafia/data/db/daos/spaces_dao.dart';

/// Singleton Drift SQLite database instance.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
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
  final now = ref.watch(todayClockProvider)();
  return TodayWeatherContext(
    temperatureC: 22,
    humidityPercent: 64,
    sunrise: DateTime(now.year, now.month, now.day, 6, 0),
    sunset: DateTime(now.year, now.month, now.day, 18, 0),
  );
});

/// Selected space filter (`null` = All Spaces) for Today & My Plants.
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

final plantsStreamProvider = StreamProvider<List<Plant>>((ref) {
  return ref.watch(plantsDaoProvider).watchAllPlants();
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

final propagationsStreamProvider = StreamProvider<List<Propagation>>((ref) {
  return ref.watch(propagationsDaoProvider).watchActivePropagations();
});
