import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leafia/core/services/light_meter_service.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:leafia/features/plants/widgets/microclimate_space_strip.dart';
import 'package:leafia/data/db/daos/spaces_dao.dart';

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  group('LightMeterService conversions and classification', () {
    test('converts Lux <-> Foot-Candles accurately (1 fc = 10.764 lux)', () {
      expect(LightMeterService.luxToFootCandles(0), 0);
      expect(LightMeterService.luxToFootCandles(-50), 0);
      expect(
        LightMeterService.luxToFootCandles(1076.4),
        closeTo(100.0, 0.001),
      );
      expect(
        LightMeterService.footCandlesToLux(100.0),
        closeTo(1076.4, 0.001),
      );
      expect(LightMeterService.formatLux(4850), '4,850 lux');
      expect(LightMeterService.formatFootCandles(107.64), '10.0 fc');
      expect(LightMeterService.formatFootCandles(5382), '500 fc');
    });

    test('classifies Lux boundary values into Leafia 4 LightLevel tiers', () {
      expect(LightMeterService.classifyLux(-10), LightLevel.low);
      expect(LightMeterService.classifyLux(0), LightLevel.low);
      expect(LightMeterService.classifyLux(499.9), LightLevel.low);

      expect(LightMeterService.classifyLux(500), LightLevel.mediumIndirect);
      expect(LightMeterService.classifyLux(2499.9), LightLevel.mediumIndirect);

      expect(LightMeterService.classifyLux(2500), LightLevel.brightIndirect);
      expect(LightMeterService.classifyLux(10000), LightLevel.brightIndirect);

      expect(LightMeterService.classifyLux(10001), LightLevel.partialDirect);
      expect(LightMeterService.classifyLux(25000), LightLevel.partialDirect);
    });

    test('dial fraction mapping and inverse preserve band boundaries', () {
      expect(LightMeterService.luxToDialFraction(0), closeTo(0.0, 1e-6));
      expect(LightMeterService.luxToDialFraction(500), closeTo(0.25, 1e-6));
      expect(LightMeterService.luxToDialFraction(2500), closeTo(0.50, 1e-6));
      expect(LightMeterService.luxToDialFraction(10000), closeTo(0.75, 1e-6));
      expect(LightMeterService.luxToDialFraction(30000), closeTo(1.0, 1e-6));

      for (final sampleLux in [100.0, 500.0, 1400.0, 2500.0, 6200.0, 18000.0]) {
        final fraction = LightMeterService.luxToDialFraction(sampleLux);
        final roundTrip = LightMeterService.dialFractionToLux(fraction);
        expect(roundTrip, closeTo(sampleLux, 0.5));
      }
    });
  });

  group('LuxStabilityAverager', () {
    test('averages samples over 3s window and detects steady vs jittery holds', () {
      final averager = LuxStabilityAverager(
        holdDuration: const Duration(seconds: 3),
      );
      final t0 = DateTime(2026, 12, 28, 10, 0, 0);
      averager.start(t0, initialLux: 4000);

      final mid = averager.addSample(4200, t0.add(const Duration(milliseconds: 1500)));
      expect(mid.progress, closeTo(0.5, 0.01));
      expect(mid.isComplete, isFalse);
      expect(mid.isSteady, isTrue);
      expect(mid.averageLux, closeTo(4100, 0.1));

      final done = averager.addSample(4100, t0.add(const Duration(seconds: 3)));
      expect(done.progress, 1.0);
      expect(done.isComplete, isTrue);
      expect(done.isSteady, isTrue);
      expect(done.averageLux, closeTo(4100, 0.1));

      // Jittery reading swings widely (>25% spread).
      averager.start(t0, initialLux: 500);
      final jittery = averager.addSample(8000, t0.add(const Duration(seconds: 1)));
      expect(jittery.isSteady, isFalse);
    });
  });

  group('Spot matching and SpacesDao Lux persistence', () {
    test('matchEncyclopediaForLux ranks exact Lux fits and respects petSafeOnly', () {
      final lowMatches = LightMeterService.matchEncyclopediaForLux(
        300,
        petSafeOnly: true,
      );
      expect(lowMatches, isNotEmpty);
      expect(lowMatches.every((m) => m.entry.petSafe), isTrue);
      expect(
        lowMatches.any((m) => m.entry.speciesKey == 'cast_iron_plant'),
        isTrue,
      );

      final sunnyMatches = LightMeterService.matchEncyclopediaForLux(16000);
      expect(sunnyMatches, isNotEmpty);
      expect(sunnyMatches.first.isExactLuxRange, isTrue);
    });

    test('SpacesDao.updateSpaceMeasuredLux persists Lux and optional LightLevel', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      final spaceId = await db.spacesDao.createSpace(
        SpacesCompanion.insert(
          name: 'East Veranda',
          lightLevel: LightLevel.low,
          airflowNote: const Value('Breezy'),
        ),
      );

      final updated = await db.spacesDao.updateSpaceMeasuredLux(
        spaceId: spaceId,
        measuredLux: 4800,
        lightLevel: LightLevel.brightIndirect,
      );
      expect(updated, isTrue);

      final space = await db.spacesDao.getSpaceById(spaceId);
      expect(space, isNotNull);
      expect(space!.measuredLux, 4800);
      expect(space.lightLevel, LightLevel.brightIndirect);

      final summary = formatSpaceSummaryLine(
        SpaceWithPlantCount(space: space, plantCount: 2),
      );
      expect(summary, contains('4,800 lux'));
      expect(summary, contains('Bright Indirect'));
      expect(summary, contains('2 plants'));
    });

    test('matchCollectionForLux surfaces matching user potted plants', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      final spaceId = await db.spacesDao.createSpace(
        SpacesCompanion.insert(
          name: 'Living Room',
          lightLevel: LightLevel.brightIndirect,
        ),
      );
      await db.plantsDao.createPlant(
        PlantsCompanion.insert(
          spaceId: spaceId,
          nickname: 'Monty',
          speciesName: 'Monstera deliciosa',
          potMaterial: PotMaterial.terracotta,
          wateringMethod: WateringMethod.topWater,
        ),
      );

      final summaries = await db.plantsDao.watchPlantSummaries().first;
      final brightMatches = LightMeterService.matchCollectionForLux(
        5000,
        summaries,
      );
      expect(brightMatches, hasLength(1));
      expect(brightMatches.single.summary.plant.nickname, 'Monty');
      expect(brightMatches.single.isIdealMatch, isTrue);
    });
  });
}
