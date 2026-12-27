import 'package:drift/drift.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:leafia/data/db/tables/plants.dart';

/// Plant health diagnosis records attached to a potted plant (Drift schema v2).
class HealthDiagnoses extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get plantId => integer().references(
    Plants,
    #id,
    onDelete: KeyAction.cascade,
  )();
  TextColumn get photoPath => text().nullable()();
  TextColumn get symptomSummary => text().withDefault(const Constant(''))();
  TextColumn get diagnosisTitle => text().withLength(min: 1, max: 160)();
  TextColumn get causeCategory =>
      text().withDefault(const Constant('environmental'))();
  TextColumn get severity => text().withDefault(const Constant('moderate'))();
  TextColumn get treatmentPlan => text().withDefault(const Constant(''))();
  TextColumn get status => textEnum<HealthDiagnosisStatus>().clientDefault(
    () => HealthDiagnosisStatus.active.name,
  )();
  DateTimeColumn get diagnosedAt =>
      dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get resolvedAt => dateTime().nullable()();
}
