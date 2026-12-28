import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:leafia/core/services/openrouter_service.dart';
import 'package:leafia/core/services/plant_doctor_service.dart';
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

  group('PlantDoctorService offline diagnostic library integrity', () {
    test('contains >= 25 distinct, well-formed houseplant ailments', () {
      const library = PlantDoctorService.offlineLibrary;
      expect(library.length, greaterThanOrEqualTo(25));

      final ids = library.map((e) => e.id).toSet();
      expect(ids.length, library.length, reason: 'Every ailment ID must be unique');

      const requiredIds = {
        'overwatering_root_rot',
        'underwatering',
        'spider_mites',
        'fungus_gnats',
        'mealybugs',
        'thrips',
        'scale',
        'powdery_mildew',
        'leaf_spot',
        'low_humidity_brown_tips',
        'sunburn',
        'etiolation',
        'cold_draft_shock',
        'rootbound_stress',
        'fertilizer_burn',
        'iron_chlorosis',
        'edema',
        'repot_shock',
        'crown_rot',
        'botrytis_gray_mold',
        'aphids',
        'whiteflies',
        'heat_leaf_curl',
        'fluoride_mineral_burn',
        'seasonal_dormancy_drop',
      };
      expect(ids.containsAll(requiredIds), isTrue);

      for (final entry in library) {
        expect(entry.title.trim(), isNotEmpty);
        expect(entry.causeCategory.trim(), isNotEmpty);
        expect({'low', 'moderate', 'high'}, contains(entry.severity));
        expect(entry.affectedParts, isNotEmpty);
        expect(entry.symptomTags, isNotEmpty);
        expect(entry.summary.trim(), isNotEmpty);
        expect(entry.treatmentSteps, isNotEmpty);
        expect(entry.preventionAdvice.trim(), isNotEmpty);
      }
    });

    test('every AffectedPart symptom tag maps cleanly to at least one offline match', () {
      expect(AffectedPart.values, hasLength(4));
      for (final part in AffectedPart.values) {
        expect(part.displayName, isNotEmpty);
        expect(part.label, part.displayName);
        expect(part.symptomTags, isNotEmpty);

        for (final tag in part.symptomTags) {
          final matches = PlantDoctorService.diagnoseOffline(
            part: part,
            symptoms: {tag},
            limit: 5,
          );
          expect(
            matches,
            isNotEmpty,
            reason: 'Expected at least one ailment for $part / "$tag"',
          );
        }
      }
    });
  });

  group('PlantDoctorContext formatting', () {
    test('toPromptSummary includes populated Drift fields and omits empty ones', () {
      const empty = PlantDoctorContext();
      expect(empty.hasContext, isFalse);
      expect(empty.toPromptSummary(), isEmpty);

      const full = PlantDoctorContext(
        plantId: 7,
        nickname: 'Monty',
        speciesName: 'Monstera deliciosa',
        potMaterial: PotMaterial.ceramic,
        potSizeInches: 8.0,
        hasDrainage: false,
        soilMixName: 'Chunky Aroid Mix',
        spaceName: 'East Veranda',
        lightLevel: LightLevel.brightIndirect,
        measuredLux: 3400,
        recentCareSummary: 'Watered 2 days ago',
        stillDampCount: 3,
        activeDiagnosesSummary: 'Suspected root rot (active)',
      );

      expect(full.hasContext, isTrue);
      expect(full.displayLabel, 'Monty (Monstera deliciosa)');

      final summary = full.toPromptSummary();
      expect(summary, contains('Monty (Monstera deliciosa)'));
      expect(summary, contains('Ceramic, 8 in, NO drainage hole'));
      expect(summary, contains('Soil mix: Chunky Aroid Mix'));
      expect(summary, contains('East Veranda • Bright Indirect • 3400 lux measured'));
      expect(summary, contains('Recent care: Watered 2 days ago'));
      expect(summary, contains('Still Damp'));
      expect(summary, contains('3'));
      expect(summary, contains('Suspected root rot'));
    });
  });

  group('PlantDoctorService offline triage ranking', () {
    test('ranks root rot, spider mites, powdery mildew, and chlorosis accurately', () {
      final rootRot = PlantDoctorService.diagnoseOffline(
        part: AffectedPart.soilRoots,
        symptoms: {
          'Soil stays wet for days',
          'Sour, swampy or rotten odor',
          'Yellowing leaves',
        },
      );
      expect(rootRot, isNotEmpty);
      expect(rootRot.first.id, 'overwatering_root_rot');
      expect(rootRot.first.severity, 'high');
      expect(rootRot.first.formattedTreatmentPlan, contains('1.'));
      expect(rootRot.first.formattedTreatmentPlan, contains('Prevention:'));

      final spiderMites = PlantDoctorService.diagnoseOffline(
        part: AffectedPart.pestsVisible,
        symptoms: {'Fine webbing under leaves'},
      );
      expect(spiderMites, isNotEmpty);
      expect(spiderMites.first.id, 'spider_mites');
      expect(spiderMites.first.recommendQuarantine, isTrue);
      expect(spiderMites.first.recommendedTreatmentIntervalDays, 4);

      final mildew = PlantDoctorService.diagnoseOffline(
        part: AffectedPart.leaves,
        symptoms: {'White powdery coating'},
      );
      expect(mildew.first.id, 'powdery_mildew');

      final chlorosis = PlantDoctorService.diagnoseOffline(
        part: AffectedPart.leaves,
        symptoms: {'Yellow leaves with green veins'},
      );
      expect(chlorosis.first.id, 'iron_chlorosis');

      final queryEdema = PlantDoctorService.diagnoseOffline(
        query: 'translucent corky blisters edema',
      );
      expect(queryEdema, isNotEmpty);
      expect(queryEdema.first.id, 'edema');

      final queryFluoride = PlantDoctorService.diagnoseOffline(
        query: 'tap water fluoride brown tips',
      );
      expect(queryFluoride, isNotEmpty);
      expect(queryFluoride.first.id, 'fluoride_mineral_burn');
    });

    test('handles empty query defaults and limit boundaries cleanly', () {
      final defaults = PlantDoctorService.diagnoseOffline(limit: 4);
      expect(defaults, hasLength(4));
      expect(PlantDoctorService.diagnoseOffline(limit: 0), isEmpty);
    });
  });

  group('PlantDoctorService AI vision diagnosis & fallbacks', () {
    test('sends plantContext, symptomNotes, and JPEG data URI and parses fenced JSON', () async {
      final store = _MemorySecureKeyStore();
      await store.write(
        OpenRouterService.secureApiKeyStorageKey,
        'sk-or-v1-doctor-key',
      );

      late Map<String, dynamic> capturedBody;
      final mockClient = MockClient((request) async {
        capturedBody = jsonDecode(request.body) as Map<String, dynamic>;
        const aiJson = '''
```json
{
  "candidates": [
    {
      "id": "thrips",
      "title": "Thrips Infestation",
      "cause_category": "pest",
      "severity": "severe",
      "confidence_percent": 91,
      "summary": "Silvery feeding scars and tiny black specks along the midrib indicate active thrips.",
      "treatment_steps": [
        "Isolate the plant immediately.",
        "Apply spinosad spray to both leaf surfaces."
      ],
      "prevention_advice": "Inspect new leaves weekly.",
      "recommend_quarantine": true,
      "recommended_treatment_interval_days": 4
    },
    {
      "id": "spider_mites",
      "title": "Spider Mites",
      "cause_category": "pest",
      "severity": "high",
      "confidence_percent": 52,
      "summary": "Fine stippling could also reflect early mite feeding.",
      "treatment_steps": [
        "Rinse undersides and apply insecticidal soap."
      ],
      "prevention_advice": "Keep humidity above 45%.",
      "recommend_quarantine": true,
      "recommended_treatment_interval_days": 5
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
                'message': {'content': aiJson},
              },
            ],
          }),
          200,
        );
      });

      final service = PlantDoctorService(
        openRouterService: OpenRouterService(
          httpClient: mockClient,
          keyStore: store,
        ),
      );

      const context = PlantDoctorContext(
        plantId: 12,
        nickname: 'Monstera Del',
        speciesName: 'Monstera deliciosa',
        potMaterial: PotMaterial.terracotta,
        potSizeInches: 6,
        hasDrainage: true,
        soilMixName: 'Chunky Aroid Mix',
        spaceName: 'Living Room Window',
        lightLevel: LightLevel.brightIndirect,
        measuredLux: 4200,
      );

      final result = await service.diagnoseFromPhoto(
        imageBytes: Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 1, 2, 3]),
        plantContext: context,
        symptomNotes: 'Silvery streaks and tiny black dots on new leaf',
      );

      // Verify prompt injection & vision image attachment
      final messages = capturedBody['messages'] as List<dynamic>;
      final userParts =
          (messages[1] as Map<String, dynamic>)['content'] as List<dynamic>;
      final userText = (userParts[0] as Map<String, dynamic>)['text'] as String;
      final imageUrl =
          ((userParts[1] as Map<String, dynamic>)['image_url']
                  as Map<String, dynamic>)['url']
              as String;

      expect(userText, contains('Monstera Del (Monstera deliciosa)'));
      expect(userText, contains('Chunky Aroid Mix'));
      expect(userText, contains('4200 lux measured'));
      expect(userText, contains('Silvery streaks'));
      expect(imageUrl, startsWith('data:image/jpeg;base64,'));

      // Verify structured response parsing & severity normalization ('severe' -> 'high')
      expect(result.isFromAi, isTrue);
      expect(result.source, PlantDiagnosisSource.openRouterAi);
      expect(result.modelUsed, 'openrouter/free');
      expect(result.fallbackReason, isNull);
      expect(result.candidates, hasLength(2));
      expect(result.candidates.first.id, 'thrips');
      expect(result.candidates.first.severity, 'high');
      expect(result.candidates.first.confidencePercent, 91);
      expect(result.candidates.first.recommendQuarantine, isTrue);
      expect(result.candidates.first.recommendedTreatmentIntervalDays, 4);
    });

    test('gracefully falls back to offline library on missing key, 401, 429, timeout, and bad JSON', () async {
      final store = _MemorySecureKeyStore();
      final bytes = Uint8List.fromList([1, 2, 3, 4]);

      // 1. Missing API key (with stillDamp + no drainage context cue)
      final missingService = PlantDoctorService(
        openRouterService: OpenRouterService(
          httpClient: MockClient((_) async => http.Response('{}', 200)),
          keyStore: store,
        ),
      );
      final missingRes = await missingService.diagnoseFromPhoto(
        imageBytes: bytes,
        plantContext: const PlantDoctorContext(
          hasDrainage: false,
          stillDampCount: 3,
        ),
      );
      expect(missingRes.isFromAi, isFalse);
      expect(missingRes.source, PlantDiagnosisSource.offlineLibrary);
      expect(missingRes.fallbackReason, contains('No OpenRouter API key'));
      expect(missingRes.candidates, isNotEmpty);
      expect(missingRes.candidates.first.id, 'overwatering_root_rot');

      await store.write(
        OpenRouterService.secureApiKeyStorageKey,
        'sk-or-v1-key',
      );

      // 2. 401 Unauthorized
      final unauthService = PlantDoctorService(
        openRouterService: OpenRouterService(
          httpClient: MockClient((_) async => http.Response('Unauthorized', 401)),
          keyStore: store,
        ),
      );
      final unauthRes = await unauthService.diagnoseFromPhoto(
        imageBytes: bytes,
        symptomNotes: 'white cottony fluff on stems',
      );
      expect(unauthRes.isFromAi, isFalse);
      expect(unauthRes.fallbackReason, contains('401'));
      expect(unauthRes.candidates.first.id, 'mealybugs');

      // 3. 429 Rate Limited
      final rateService = PlantDoctorService(
        openRouterService: OpenRouterService(
          httpClient: MockClient((_) async => http.Response('Rate limited', 429)),
          keyStore: store,
        ),
      );
      final rateRes = await rateService.diagnoseFromPhoto(
        imageBytes: bytes,
        symptomNotes: 'fine webbing under leaves',
      );
      expect(rateRes.isFromAi, isFalse);
      expect(rateRes.fallbackReason, contains('429'));
      expect(rateRes.candidates.first.id, 'spider_mites');

      // 4. Timeout
      final timeoutService = PlantDoctorService(
        openRouterService: OpenRouterService(
          httpClient: MockClient((_) => Completer<http.Response>().future),
          keyStore: store,
          timeout: const Duration(milliseconds: 20),
        ),
      );
      final timeoutRes = await timeoutService.diagnoseFromPhoto(
        imageBytes: bytes,
      );
      expect(timeoutRes.isFromAi, isFalse);
      expect(timeoutRes.fallbackReason, contains('timed out'));
      expect(timeoutRes.candidates, isNotEmpty);

      // 5. Unparseable AI text
      final badJsonService = PlantDoctorService(
        openRouterService: OpenRouterService(
          httpClient: MockClient((_) async {
            return http.Response(
              jsonEncode({
                'model': 'openrouter/free',
                'choices': [
                  {
                    'message': {'content': 'Sorry, I cannot tell from this photo.'},
                  },
                ],
              }),
              200,
            );
          }),
          keyStore: store,
        ),
      );
      final badJsonRes = await badJsonService.diagnoseFromPhoto(
        imageBytes: bytes,
        symptomNotes: 'bleached scorched leaves',
      );
      expect(badJsonRes.isFromAi, isFalse);
      expect(badJsonRes.fallbackReason, isNotNull);
      expect(badJsonRes.candidates.first.id, 'sunburn');
    });
  });
}
