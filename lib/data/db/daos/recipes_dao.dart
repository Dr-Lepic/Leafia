import 'dart:async';

import 'package:drift/drift.dart';
import 'package:leafia/core/services/soil_mix_validator.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:leafia/data/db/tables/care_logs.dart';
import 'package:leafia/data/db/tables/care_schedules.dart';
import 'package:leafia/data/db/tables/fertilizers.dart';
import 'package:leafia/data/db/tables/plants.dart';
import 'package:leafia/data/db/tables/soil_mixes.dart';

part 'recipes_dao.g.dart';

/// Soil mix paired with its ordered ingredient breakdown and assigned plant count.
class SoilMixWithIngredients {
  const SoilMixWithIngredients({
    required this.mix,
    required this.ingredients,
    this.plantCount = 0,
  });

  final SoilMix mix;
  final List<SoilMixIngredient> ingredients;
  final int plantCount;
}

/// Fertilizer paired with usage stats across active schedules and feeding logs.
class FertilizerSummary {
  const FertilizerSummary({
    required this.fertilizer,
    this.plantCount = 0,
    this.lastAppliedAt,
    this.typicalIntervalDays,
  });

  final Fertilizer fertilizer;
  final int plantCount;
  final DateTime? lastAppliedAt;
  final int? typicalIntervalDays;
}

/// Completed fertilizing log entry joined with plant and optional fertilizer names.
class FeedingLogEntry {
  const FeedingLogEntry({
    required this.log,
    required this.plantName,
    this.fertilizerName,
  });

  final CareLog log;
  final String plantName;
  final String? fertilizerName;
}

@DriftAccessor(
  tables: [
    SoilMixes,
    SoilMixIngredients,
    Fertilizers,
    CareLogs,
    Plants,
    CareSchedules,
  ],
)
class RecipesDao extends DatabaseAccessor<AppDatabase> with _$RecipesDaoMixin {
  RecipesDao(super.db);

  Stream<List<SoilMixWithIngredients>> watchSoilMixesWithIngredients() {
    final mixesQuery = select(soilMixes).join([
      leftOuterJoin(
        soilMixIngredients,
        soilMixIngredients.mixId.equalsExp(soilMixes.id),
      ),
    ])
      ..orderBy([
        OrderingTerm.asc(soilMixes.name),
        OrderingTerm.desc(soilMixIngredients.percentage),
        OrderingTerm.asc(soilMixIngredients.id),
      ]);

    final plantsStream = select(plants).watch();

    return _combineLatest2(
      mixesQuery.watch(),
      plantsStream,
      (List<TypedResult> rows, List<Plant> allPlants) {
        final grouped = <int, SoilMix>{};
        final ingredientsByMix = <int, List<SoilMixIngredient>>{};

        for (final row in rows) {
          final mix = row.readTable(soilMixes);
          grouped.putIfAbsent(mix.id, () => mix);
          final list = ingredientsByMix.putIfAbsent(mix.id, () => []);
          final ingredient = row.readTableOrNull(soilMixIngredients);
          if (ingredient != null) {
            list.add(ingredient);
          }
        }

        final plantCountsByMix = <int, int>{};
        for (final plant in allPlants) {
          final mixId = plant.soilMixId;
          if (mixId != null) {
            plantCountsByMix[mixId] = (plantCountsByMix[mixId] ?? 0) + 1;
          }
        }

        return grouped.entries
            .map(
              (entry) => SoilMixWithIngredients(
                mix: entry.value,
                ingredients: List.unmodifiable(
                  ingredientsByMix[entry.key] ?? const [],
                ),
                plantCount: plantCountsByMix[entry.key] ?? 0,
              ),
            )
            .toList();
      },
    );
  }

  Future<int> createSoilMix({
    required String name,
    String? notes,
    required List<SoilMixIngredientInput> ingredients,
  }) async {
    SoilMixValidator.assertValid(mixName: name, ingredients: ingredients);

    return transaction(() async {
      final mixId = await into(soilMixes).insert(
        SoilMixesCompanion.insert(
          name: name.trim(),
          notes: Value(notes),
        ),
      );

      for (final ingredient in ingredients) {
        await into(soilMixIngredients).insert(
          SoilMixIngredientsCompanion.insert(
            mixId: mixId,
            ingredientName: ingredient.ingredientName.trim(),
            percentage: ingredient.percentage,
            colorHex: ingredient.colorHex,
          ),
        );
      }
      return mixId;
    });
  }

  Future<void> updateSoilMix({
    required int mixId,
    required String name,
    String? notes,
    required List<SoilMixIngredientInput> ingredients,
  }) async {
    SoilMixValidator.assertValid(mixName: name, ingredients: ingredients);

    await transaction(() async {
      await (update(soilMixes)..where((t) => t.id.equals(mixId))).write(
        SoilMixesCompanion(
          name: Value(name.trim()),
          notes: Value(notes),
        ),
      );

      await (delete(soilMixIngredients)..where((t) => t.mixId.equals(mixId)))
          .go();

      for (final ingredient in ingredients) {
        await into(soilMixIngredients).insert(
          SoilMixIngredientsCompanion.insert(
            mixId: mixId,
            ingredientName: ingredient.ingredientName.trim(),
            percentage: ingredient.percentage,
            colorHex: ingredient.colorHex,
          ),
        );
      }
    });
  }

  Future<int> deleteSoilMix(int mixId) {
    return (delete(soilMixes)..where((t) => t.id.equals(mixId))).go();
  }

  Stream<List<Fertilizer>> watchAllFertilizers() {
    return (select(fertilizers)..orderBy([(t) => OrderingTerm.asc(t.name)]))
        .watch();
  }

  Stream<List<FertilizerSummary>> watchFertilizerSummaries() {
    final fertilizersStream =
        (select(fertilizers)..orderBy([(t) => OrderingTerm.asc(t.name)]))
            .watch();
    final activeSchedulesStream = (select(
      careSchedules,
    )..where((t) => t.isActive.equals(true) & t.fertilizerId.isNotNull()))
        .watch();
    final feedingLogsStream = (select(careLogs)
          ..where((t) => t.taskType.equalsValue(CareTaskType.fertilize))
          ..where((t) => t.action.equalsValue(CareLogAction.completed))
          ..where((t) => t.fertilizerId.isNotNull()))
        .watch();

    return _combineLatest3(
      fertilizersStream,
      activeSchedulesStream,
      feedingLogsStream,
      (
        List<Fertilizer> allFertilizers,
        List<CareSchedule> activeSchedules,
        List<CareLog> completedFeedingLogs,
      ) {
        final plantIdsByFert = <int, Set<int>>{};
        final intervalsByFert = <int, List<int>>{};
        for (final schedule in activeSchedules) {
          final fertId = schedule.fertilizerId;
          if (fertId == null) continue;
          plantIdsByFert.putIfAbsent(fertId, () => <int>{}).add(
            schedule.plantId,
          );
          intervalsByFert.putIfAbsent(fertId, () => <int>[]).add(
            schedule.intervalDays,
          );
        }

        final lastAppliedByFert = <int, DateTime>{};
        for (final log in completedFeedingLogs) {
          final fertId = log.fertilizerId;
          if (fertId == null) continue;
          final currentLatest = lastAppliedByFert[fertId];
          if (currentLatest == null || log.loggedAt.isAfter(currentLatest)) {
            lastAppliedByFert[fertId] = log.loggedAt;
          }
        }

        return allFertilizers.map((fertilizer) {
          final intervals = intervalsByFert[fertilizer.id];
          return FertilizerSummary(
            fertilizer: fertilizer,
            plantCount: plantIdsByFert[fertilizer.id]?.length ?? 0,
            lastAppliedAt: lastAppliedByFert[fertilizer.id],
            typicalIntervalDays: _computeTypicalInterval(intervals),
          );
        }).toList();
      },
    );
  }

  Future<int> createFertilizer(FertilizersCompanion entry) {
    return into(fertilizers).insert(entry);
  }

  Future<bool> updateFertilizer(FertilizersCompanion entry) {
    return update(fertilizers).replace(entry);
  }

  Future<int> deleteFertilizer(int id) {
    return (delete(fertilizers)..where((t) => t.id.equals(id))).go();
  }

  Stream<List<CareLog>> watchRecentFeedingLogs({int limit = 20}) {
    return (select(careLogs)
          ..where((t) => t.taskType.equalsValue(CareTaskType.fertilize))
          ..where((t) => t.action.equalsValue(CareLogAction.completed))
          ..orderBy([(t) => OrderingTerm.desc(t.loggedAt)])
          ..limit(limit))
        .watch();
  }

  Stream<List<FeedingLogEntry>> watchRecentFeedingLogEntries({int limit = 20}) {
    final query = select(careLogs).join([
      innerJoin(plants, plants.id.equalsExp(careLogs.plantId)),
      leftOuterJoin(
        fertilizers,
        fertilizers.id.equalsExp(careLogs.fertilizerId),
      ),
    ])
      ..where(careLogs.taskType.equalsValue(CareTaskType.fertilize))
      ..where(careLogs.action.equalsValue(CareLogAction.completed))
      ..orderBy([
        OrderingTerm.desc(careLogs.loggedAt),
        OrderingTerm.desc(careLogs.id),
      ])
      ..limit(limit);

    return query.watch().map((rows) {
      return rows.map((row) {
        final log = row.readTable(careLogs);
        final plant = row.readTable(plants);
        final fertilizer = row.readTableOrNull(fertilizers);
        return FeedingLogEntry(
          log: log,
          plantName: plant.nickname,
          fertilizerName: fertilizer?.name,
        );
      }).toList();
    });
  }

  static int? _computeTypicalInterval(List<int>? intervals) {
    if (intervals == null || intervals.isEmpty) return null;
    final frequency = <int, int>{};
    for (final days in intervals) {
      frequency[days] = (frequency[days] ?? 0) + 1;
    }
    int? bestDays;
    var bestCount = -1;
    for (final entry in frequency.entries) {
      if (entry.value > bestCount ||
          (entry.value == bestCount &&
              (bestDays == null || entry.key < bestDays))) {
        bestDays = entry.key;
        bestCount = entry.value;
      }
    }
    return bestDays;
  }
}

Stream<R> _combineLatest2<A, B, R>(
  Stream<A> streamA,
  Stream<B> streamB,
  R Function(A a, B b) combiner,
) {
  late StreamController<R> controller;
  StreamSubscription<A>? subA;
  StreamSubscription<B>? subB;
  A? latestA;
  B? latestB;
  var hasA = false;
  var hasB = false;
  var doneCount = 0;

  void emitIfReady() {
    if (hasA && hasB && !controller.isClosed) {
      controller.add(combiner(latestA as A, latestB as B));
    }
  }

  void handleDone() {
    doneCount++;
    if (doneCount == 2 && !controller.isClosed) {
      controller.close();
    }
  }

  controller = StreamController<R>(
    onListen: () {
      subA = streamA.listen(
        (value) {
          latestA = value;
          hasA = true;
          emitIfReady();
        },
        onError: controller.addError,
        onDone: handleDone,
      );
      subB = streamB.listen(
        (value) {
          latestB = value;
          hasB = true;
          emitIfReady();
        },
        onError: controller.addError,
        onDone: handleDone,
      );
    },
    onPause: () {
      subA?.pause();
      subB?.pause();
    },
    onResume: () {
      subA?.resume();
      subB?.resume();
    },
    onCancel: () async {
      await Future.wait([
        if (subA != null) subA!.cancel(),
        if (subB != null) subB!.cancel(),
      ]);
    },
  );

  return controller.stream;
}

Stream<R> _combineLatest3<A, B, C, R>(
  Stream<A> streamA,
  Stream<B> streamB,
  Stream<C> streamC,
  R Function(A a, B b, C c) combiner,
) {
  late StreamController<R> controller;
  StreamSubscription<A>? subA;
  StreamSubscription<B>? subB;
  StreamSubscription<C>? subC;
  A? latestA;
  B? latestB;
  C? latestC;
  var hasA = false;
  var hasB = false;
  var hasC = false;
  var doneCount = 0;

  void emitIfReady() {
    if (hasA && hasB && hasC && !controller.isClosed) {
      controller.add(combiner(latestA as A, latestB as B, latestC as C));
    }
  }

  void handleDone() {
    doneCount++;
    if (doneCount == 3 && !controller.isClosed) {
      controller.close();
    }
  }

  controller = StreamController<R>(
    onListen: () {
      subA = streamA.listen(
        (value) {
          latestA = value;
          hasA = true;
          emitIfReady();
        },
        onError: controller.addError,
        onDone: handleDone,
      );
      subB = streamB.listen(
        (value) {
          latestB = value;
          hasB = true;
          emitIfReady();
        },
        onError: controller.addError,
        onDone: handleDone,
      );
      subC = streamC.listen(
        (value) {
          latestC = value;
          hasC = true;
          emitIfReady();
        },
        onError: controller.addError,
        onDone: handleDone,
      );
    },
    onPause: () {
      subA?.pause();
      subB?.pause();
      subC?.pause();
    },
    onResume: () {
      subA?.resume();
      subB?.resume();
      subC?.resume();
    },
    onCancel: () async {
      await Future.wait([
        if (subA != null) subA!.cancel(),
        if (subB != null) subB!.cancel(),
        if (subC != null) subC!.cancel(),
      ]);
    },
  );

  return controller.stream;
}
