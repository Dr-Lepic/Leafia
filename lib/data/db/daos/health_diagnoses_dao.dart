import 'package:drift/drift.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:leafia/data/db/tables/health_diagnoses.dart';

part 'health_diagnoses_dao.g.dart';

@DriftAccessor(tables: [HealthDiagnoses])
class HealthDiagnosesDao extends DatabaseAccessor<AppDatabase>
    with _$HealthDiagnosesDaoMixin {
  HealthDiagnosesDao(super.db);

  Stream<List<HealthDiagnose>> watchDiagnosesForPlant(int plantId) {
    return (select(healthDiagnoses)
          ..where((t) => t.plantId.equals(plantId))
          ..orderBy([
            (t) => OrderingTerm.desc(t.diagnosedAt),
            (t) => OrderingTerm.desc(t.id),
          ]))
        .watch();
  }

  Future<int> createDiagnosis(HealthDiagnosesCompanion entry) {
    return into(healthDiagnoses).insert(entry);
  }

  Future<bool> updateDiagnosisStatus(
    int id,
    HealthDiagnosisStatus status, {
    DateTime? resolvedAt,
  }) async {
    final effectiveResolvedAt = status == HealthDiagnosisStatus.recovered
        ? (resolvedAt ?? DateTime.now())
        : null;
    return (await (update(healthDiagnoses)..where((t) => t.id.equals(id)))
            .write(
              HealthDiagnosesCompanion(
                status: Value(status),
                resolvedAt: Value(effectiveResolvedAt),
              ),
            )) >
        0;
  }

  Future<int> deleteDiagnosis(int id) {
    return (delete(healthDiagnoses)..where((t) => t.id.equals(id))).go();
  }
}
