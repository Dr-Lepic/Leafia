import 'package:drift/drift.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/db/tables/spaces.dart';

part 'spaces_dao.g.dart';

@DriftAccessor(tables: [Spaces])
class SpacesDao extends DatabaseAccessor<AppDatabase> with _$SpacesDaoMixin {
  SpacesDao(super.db);

  Stream<List<Space>> watchAllSpaces() {
    return (select(spaces)..orderBy([
          (t) => OrderingTerm.asc(t.sortOrder),
          (t) => OrderingTerm.asc(t.id),
        ]))
        .watch();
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
