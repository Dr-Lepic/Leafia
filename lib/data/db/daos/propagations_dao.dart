import 'package:drift/drift.dart';
import 'package:leafia/core/services/adaptive_watering_scheduler.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:leafia/data/db/tables/propagations.dart';

part 'propagations_dao.g.dart';

@DriftAccessor(tables: [Propagations])
class PropagationsDao extends DatabaseAccessor<AppDatabase>
    with _$PropagationsDaoMixin {
  PropagationsDao(super.db);

  Stream<List<Propagation>> watchAllPropagations() {
    return (select(propagations)
          ..orderBy([(t) => OrderingTerm.desc(t.startedAt)]))
        .watch();
  }

  Stream<List<Propagation>> watchActivePropagations() {
    return (select(propagations)
          ..where((t) => t.stage.equalsValue(PropagationStage.potted).not())
          ..orderBy([(t) => OrderingTerm.desc(t.startedAt)]))
        .watch();
  }

  Future<int> createPropagation(PropagationsCompanion entry) {
    return into(propagations).insert(entry);
  }

  Future<bool> updatePropagation(PropagationsCompanion entry) {
    return update(propagations).replace(entry);
  }

  Future<bool> updatePropagationFields(
    int id,
    PropagationsCompanion entry,
  ) async {
    return (await (update(
          propagations,
        )..where((t) => t.id.equals(id))).write(entry)) >
        0;
  }

  Future<int> deletePropagation(int id) {
    return (delete(propagations)..where((t) => t.id.equals(id))).go();
  }

  Future<void> refreshPropagationWater(int id, {DateTime? now}) async {
    final timestamp = now ?? DateTime.now();
    final item = await (select(propagations)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
    if (item == null) return;

    final interval = item.waterRefreshIntervalDays ?? 5;
    final nextDue = AdaptiveWateringScheduler.dateOnly(timestamp).add(
      Duration(days: interval),
    );
    await (update(propagations)..where((t) => t.id.equals(id))).write(
      PropagationsCompanion(nextWaterRefreshAt: Value(nextDue)),
    );
  }

  Future<void> advanceStage(int id, PropagationStage stage) {
    return (update(propagations)..where((t) => t.id.equals(id))).write(
      PropagationsCompanion(stage: Value(stage)),
    );
  }
}
