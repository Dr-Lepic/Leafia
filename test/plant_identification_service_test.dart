import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:leafia/core/services/openrouter_service.dart';
import 'package:leafia/core/services/plant_identification_service.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MemorySecureKeyStore implements SecureKeyStore {
  final Map<String, String> _values = {};

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> write(String key, String value) async {
    _values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    _values.remove(key);
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('PlantIdentificationService AI parsing & enrichment', () {
    test('parses fenced JSON top-3 candidates and enriches matches with local Encyclopedia', () async {
      final store = _MemorySecureKeyStore();
      await store.write(
        OpenRouterService.secureApiKeyStorageKey,
        'sk-or-v1-testkey',
      );

      final mockClient = MockClient((_) async {
        const fencedJson = '''
```json
{
  "candidates": [
    {
      "common_name": "Swiss Cheese Plant",
      "species_name": "Monstera deliciosa",
      "family": "Araceae",
      "origin": "Central America",
      "confidence_percent": 94,
      "light_level": "brightIndirect",
      "watering_days": 7,
      "watering_method": "topWater",
      "recommended_soil_mix": "Chunky Aroid Mix",
      "care_summary": "Bright indirect light and chunky soil.",
      "reasoning": "Large glossy fenestrated heart leaves.",
      "toxicity": {
        "cats": "toxic",
        "dogs": "toxic",
        "humans": "mildIrritant",
        "compound": "Calcium oxalate",
        "symptoms": "Oral irritation",
        "safety_tip": "Keep away from pets"
      }
    },
    {
      "common_name": "Mini Monstera",
      "species_name": "Rhaphidophora tetrasperma",
      "confidence_percent": 68,
      "light_level": "brightIndirect",
      "watering_days": 7
    },
    {
      "common_name": "Rare Velvet Anthurium",
      "species_name": "Anthurium clarinervium",
      "family": "Araceae",
      "origin": "Chiapas, Mexico",
      "confidence_percent": 42,
      "light_level": "brightIndirect",
      "watering_days": 6,
      "toxicity": {
        "cats": "toxic",
        "dogs": "toxic",
        "humans": "mildIrritant",
        "compound": "Calcium oxalate crystals",
        "symptoms": "Drooling if chewed",
        "safety_tip": "Elevate from pets"
      }
    }
  ]
}
```
''';
        return http.Response(
          jsonEncode({
            'model': 'openrouter/free',
            'choices': [
              {
                'message': {'content': fencedJson},
              },
            ],
          }),
          200,
        );
      });

      final openRouter = OpenRouterService(
        httpClient: mockClient,
        keyStore: store,
      );
      final service = PlantIdentificationService(openRouterService: openRouter);

      final result = await service.identifyFromPhoto(
        imageBytes: Uint8List.fromList([1, 2, 3, 4]),
      );

      expect(result.isFromAi, isTrue);
      expect(result.modelUsed, 'openrouter/free');
      expect(result.fallbackReason, isNull);
      expect(result.candidates, hasLength(3));

      // First match is enriched with local PlantEncyclopedia entry.
      final top = result.candidates.first;
      expect(top.commonName, 'Monstera Deliciosa');
      expect(top.speciesName, 'Monstera deliciosa');
      expect(top.confidencePercent, 94);
      expect(top.encyclopediaMatch, isNotNull);
      expect(top.encyclopediaMatch!.speciesKey, 'monstera_deliciosa');
      expect(top.toxicity.cats, ToxicityLevel.toxic);
      expect(top.toxicity.dogs, ToxicityLevel.toxic);

      // Uncatalogued exotic species still preserves AI toxicity profile cleanly.
      final third = result.candidates[2];
      expect(third.speciesName, 'Anthurium clarinervium');
      expect(third.toxicity.cats, ToxicityLevel.toxic);
      expect(third.toxicity.toxinCompound, contains('oxalate'));
    });

    test('degrades cleanly to offline matcher when API key is missing or 429 rate-limited', () async {
      final store = _MemorySecureKeyStore();
      final openRouterMissing = OpenRouterService(
        httpClient: MockClient((_) async => http.Response('{}', 200)),
        keyStore: store,
      );
      final serviceMissing = PlantIdentificationService(
        openRouterService: openRouterMissing,
      );

      final missingResult = await serviceMissing.identifyFromPhoto(
        imageBytes: Uint8List.fromList([1, 2, 3]),
      );
      expect(missingResult.isFromAi, isFalse);
      expect(missingResult.fallbackReason, contains('No OpenRouter API key'));
      expect(missingResult.candidates, isNotEmpty);

      // 429 rate limit fallback
      await store.write(
        OpenRouterService.secureApiKeyStorageKey,
        'sk-or-v1-key',
      );
      final openRouter429 = OpenRouterService(
        httpClient: MockClient((_) async => http.Response('Rate limit', 429)),
        keyStore: store,
      );
      final service429 = PlantIdentificationService(
        openRouterService: openRouter429,
      );

      final rateResult = await service429.identifyFromPhoto(
        imageBytes: Uint8List.fromList([1, 2, 3]),
        userHint: 'pothos',
      );
      expect(rateResult.isFromAi, isFalse);
      expect(rateResult.fallbackReason, contains('429'));
      expect(
        rateResult.candidates.any(
          (c) => c.commonName.toLowerCase().contains('pothos'),
        ),
        isTrue,
      );
    });
  });

  group('PlantIdentificationService 100% offline visual matcher', () {
    test('matches fenestrated trailing plants, fleshy succulents, and pink/red foliage', () {
      final fenestratedTrailing = PlantIdentificationService.identifyOffline(
        const OfflineVisualAttributes(
          leafShape: LeafShapeFilter.fenestratedSplit,
          growthHabit: GrowthHabitFilter.trailingClimbing,
        ),
      );
      expect(fenestratedTrailing, isNotEmpty);
      expect(
        fenestratedTrailing.any(
          (c) => c.encyclopediaMatch?.speciesKey == 'monstera_adansonii',
        ),
        isTrue,
      );

      final succulents = PlantIdentificationService.identifyOffline(
        const OfflineVisualAttributes(
          leafShape: LeafShapeFilter.succulentFleshy,
        ),
      );
      expect(succulents, isNotEmpty);
      expect(
        succulents.any(
          (c) => c.commonName.toLowerCase().contains('jade') ||
              c.commonName.toLowerCase().contains('aloe'),
        ),
        isTrue,
      );

      final colorful = PlantIdentificationService.identifyOffline(
        const OfflineVisualAttributes(
          variegation: VariegationFilter.colorfulRedPink,
        ),
      );
      expect(colorful, isNotEmpty);
      expect(
        colorful.any(
          (c) => c.commonName.toLowerCase().contains('polka') ||
              c.commonName.toLowerCase().contains('nerve') ||
              c.commonName.toLowerCase().contains('pink'),
        ),
        isTrue,
      );
    });
  });
}
