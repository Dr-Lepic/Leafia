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

final spacesStreamProvider = StreamProvider<List<Space>>((ref) {
  return ref.watch(spacesDaoProvider).watchAllSpaces();
});

final plantsStreamProvider = StreamProvider<List<Plant>>((ref) {
  return ref.watch(plantsDaoProvider).watchAllPlants();
});

final dueSchedulesStreamProvider = StreamProvider<List<DueCareTask>>((ref) {
  final spaceId = ref.watch(selectedSpaceFilterProvider);
  return ref.watch(careDaoProvider).watchDueSchedules(spaceId: spaceId);
});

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
