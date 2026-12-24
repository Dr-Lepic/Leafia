import 'package:drift/drift.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/db/tables/plants.dart';
import 'package:leafia/data/db/tables/spaces.dart';

part 'spaces_dao.g.dart';

/// Space paired with the number of potted plants currently placed in it.
class SpaceWithPlantCount {
  const SpaceWithPlantCount({required this.space, required this.plantCount});

  final Space space;
  final int plantCount;
}

@DriftAccessor(tables: [Spaces, Plants])
class SpacesDao extends DatabaseAccessor<AppDatabase> with _$SpacesDaoMixin {
  SpacesDao(super.db);

  Stream<List<Space>> watchAllSpaces() {
    return (select(spaces)..orderBy([
          (t) => OrderingTerm.asc(t.sortOrder),
          (t) => OrderingTerm.asc(t.id),
        ]))
        .watch();
  }

  Stream<List<SpaceWithPlantCount>> watchSpacesWithCounts() {
    final plantCountExp = plants.id.count();
    final query = select(spaces).join([
      leftOuterJoin(plants, plants.spaceId.equalsExp(spaces.id)),
    ])
      ..addColumns([plantCountExp])
      ..groupBy([spaces.id])
      ..orderBy([
        OrderingTerm.asc(spaces.sortOrder),
        OrderingTerm.asc(spaces.id),
      ]);

    return query.watch().map((rows) {
      return rows.map((row) {
        return SpaceWithPlantCount(
          space: row.readTable(spaces),
          plantCount: row.read(plantCountExp) ?? 0,
        );
      }).toList();
    });
  }

  Future<Space?> getSpaceById(int id) {
    return (select(spaces)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<int> createSpace(SpacesCompanion entry) {
    return into(spaces).insert(entry);
  }

  Future<bool> updateSpace(SpacesCompanion entry) {
    return update(spaces).replace(entry);
  }

  Future<int> deleteSpace(int id) {
    return (delete(spaces)..where((t) => t.id.equals(id))).go();
  }

  /// Deletes a space only if no plants reference it. Returns `true` when deleted.
  Future<bool> deleteSpaceIfEmpty(int id) async {
    return transaction(() async {
      final assigned = await (select(plants)
            ..where((t) => t.spaceId.equals(id))
            ..limit(1))
          .get();
      if (assigned.isNotEmpty) return false;
      final removed = await (delete(spaces)..where((t) => t.id.equals(id)))
          .go();
      return removed > 0;
    });
  }

  Future<void> reorderSpaces(List<int> orderedIds) async {
    await transaction(() async {
      for (var i = 0; i < orderedIds.length; i++) {
        await (update(spaces)..where((t) => t.id.equals(orderedIds[i]))).write(
          SpacesCompanion(sortOrder: Value(i)),
        );
      }
    });
  }
}
