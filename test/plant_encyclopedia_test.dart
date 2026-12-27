import 'package:flutter_test/flutter_test.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:leafia/data/seed/plant_encyclopedia.dart';
import 'package:leafia/data/seed/starter_plants_library.dart';

void main() {
  group('PlantEncyclopedia (80+ offline houseplants & granular toxicity)', () {
    test('contains 80+ unique species with complete taxonomy, care bands, and toxicity', () {
      const entries = PlantEncyclopedia.all;
      expect(entries.length, greaterThanOrEqualTo(80));

      final seenKeys = <String>{};
      final seenCommonNames = <String>{};

      for (final entry in entries) {
        expect(
          seenKeys.add(entry.speciesKey),
          isTrue,
          reason: 'Duplicate speciesKey: ${entry.speciesKey}',
        );
        expect(
          seenCommonNames.add(entry.commonName.toLowerCase()),
          isTrue,
          reason: 'Duplicate commonName: ${entry.commonName}',
        );
        expect(entry.commonName.trim(), isNotEmpty);
        expect(entry.speciesName.trim(), isNotEmpty);
        expect(entry.family.trim(), isNotEmpty);
        expect(entry.genus.trim(), isNotEmpty);
        expect(entry.origin.trim(), isNotEmpty);
        expect(entry.recommendedSoilMixType.trim(), isNotEmpty);
        expect(entry.propagationMethods, isNotEmpty);
        expect(entry.careTip.trim(), isNotEmpty);

        expect(entry.defaultWateringDays, greaterThanOrEqualTo(1));
        expect(entry.defaultPotSizeInches, greaterThan(0));
        expect(entry.tempRangeC.min, lessThan(entry.tempRangeC.max));
        expect(
          entry.humidityRangePercent.min,
          lessThan(entry.humidityRangePercent.max),
        );
        expect(entry.soilPhRange.min, lessThan(entry.soilPhRange.max));
        expect(entry.luxRange.min, lessThan(entry.luxRange.max));

        expect(entry.toxicity.toxinCompound.trim(), isNotEmpty);
        expect(entry.toxicity.symptoms.trim(), isNotEmpty);
        expect(entry.toxicity.safetyTip.trim(), isNotEmpty);
      }
    });

    test('includes every StarterPlantsLibrary species with matching petSafe status', () {
      for (final starter in StarterPlantsLibrary.all) {
        final match = PlantEncyclopedia.findMatch(
          speciesName: starter.speciesName,
          commonName: starter.commonName,
        );
        expect(
          match,
          isNotNull,
          reason: 'Missing starter species in encyclopedia: ${starter.commonName}',
        );
        expect(
          match!.petSafe,
          starter.petSafe,
          reason: 'petSafe mismatch for ${starter.commonName}',
        );
      }
    });

    test('findMatch resolves by speciesKey, scientific name, common name, and aliases', () {
      expect(
        PlantEncyclopedia.findMatch(speciesKey: 'monstera_deliciosa')?.commonName,
        'Monstera Deliciosa',
      );
      expect(
        PlantEncyclopedia.findMatch(speciesName: 'Swiss Cheese Vine')?.speciesKey,
        'monstera_adansonii',
      );
      expect(
        PlantEncyclopedia.findMatch(speciesName: 'Sansevieria trifasciata')
            ?.speciesKey,
        'snake_plant',
      );
      expect(
        PlantEncyclopedia.findMatch(commonName: 'UFO Plant')?.speciesKey,
        'chinese_money_plant',
      );
      expect(
        PlantEncyclopedia.findMatch(speciesName: 'Unknown Imaginary Plant'),
        isNull,
      );
    });

    test('filter supports search query, LightLevel, petSafeOnly, difficulty, and fitsSpaces', () {
      final petSafe = PlantEncyclopedia.filter(petSafeOnly: true);
      expect(petSafe, isNotEmpty);
      expect(petSafe.every((e) => e.petSafe), isTrue);
      expect(
        petSafe.every(
          (e) =>
              e.toxicity.cats == ToxicityLevel.safe &&
              e.toxicity.dogs == ToxicityLevel.safe,
        ),
        isTrue,
      );

      final lowLightEasy = PlantEncyclopedia.filter(
        lightLevel: LightLevel.low,
        difficulty: PlantDifficulty.easy,
      );
      expect(lowLightEasy, isNotEmpty);
      expect(
        lowLightEasy.every(
          (e) =>
              e.recommendedLight == LightLevel.low &&
              e.difficulty == PlantDifficulty.easy,
        ),
        isTrue,
      );

      final byFamily = PlantEncyclopedia.filter(query: 'Marantaceae');
      expect(byFamily.map((e) => e.commonName), contains('Prayer Plant'));

      // Space fit checks both LightLevel and measuredLux.
      final brightSpace = Space(
        id: 1,
        name: 'Veranda',
        lightLevel: LightLevel.brightIndirect,
        airflowNote: '',
        measuredLux: 4500,
        sortOrder: 0,
        createdAt: DateTime(2026, 12, 10),
      );
      final fitting = PlantEncyclopedia.filter(fitsSpaces: [brightSpace]);
      expect(fitting, isNotEmpty);
      expect(fitting.any((e) => e.speciesKey == 'monstera_deliciosa'), isTrue);
    });

    test('IntRange and DoubleRange format cleanly and fallback toxicity works', () {
      expect(const IntRange(2500, 10000).format(' lux', commaFormat: true), '2,500–10,000 lux');
      expect(const IntRange(18, 29).format('°C'), '18–29°C');
      expect(const DoubleRange(5.5, 7.0).format(' pH'), '5.5–7.0 pH');

      final safeFallback = PlantToxicityProfile.fallbackFromPetSafe(true);
      expect(safeFallback.isCompletelySafe, isTrue);

      final toxicFallback = PlantToxicityProfile.fallbackFromPetSafe(false);
      expect(toxicFallback.isPetSafe, isFalse);
      expect(toxicFallback.worstLevel, ToxicityLevel.toxic);

      final unknownFallback = PlantToxicityProfile.fallbackFromPetSafe(null);
      expect(unknownFallback.worstLevel, ToxicityLevel.mildIrritant);
    });
  });
}
