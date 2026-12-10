import 'package:drift/drift.dart';
import 'package:leafia/core/services/soil_mix_validator.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:leafia/data/db/tables/care_logs.dart';
import 'package:leafia/data/db/tables/fertilizers.dart';
import 'package:leafia/data/db/tables/soil_mixes.dart';

part 'recipes_dao.g.dart';

/// Soil mix paired with its ordered ingredient breakdown.
class SoilMixWithIngredients {
  const SoilMixWithIngredients({
    required this.mix,
    required this.ingredients,
  });

  final SoilMix mix;
  final List<SoilMixIngredient> ingredients;
}

@DriftAccessor(tables: [SoilMixes, SoilMixIngredients, Fertilizers, CareLogs])
class RecipesDao extends DatabaseAccessor<AppDatabase> with _$RecipesDaoMixin {
  RecipesDao(super.db);

  Stream<List<SoilMixWithIngredients>> watchSoilMixesWithIngredients() {
    final query = select(soilMixes).join([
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

    return query.watch().map((rows) {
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

      return grouped.entries
          .map(
            (entry) => SoilMixWithIngredients(
              mix: entry.value,
              ingredients: List.unmodifiable(
                ingredientsByMix[entry.key] ?? const [],
              ),
            ),
          )
          .toList();
    });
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
}
