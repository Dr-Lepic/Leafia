import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:leafia/core/services/botanist_chat_service.dart';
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

  group('BotanistChatService online OpenRouter integration', () {
    test('injects PlantDoctorContext and recent history into OpenRouter chatCompletion', () async {
      final store = _MemorySecureKeyStore();
      await store.write(
        OpenRouterService.secureApiKeyStorageKey,
        'sk-or-v1-botanist-key',
      );

      late Map<String, dynamic> capturedBody;
      final mockClient = MockClient((request) async {
        capturedBody = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({
            'model': 'google/gemma-3-27b-it:free',
            'choices': [
              {
                'message': {
                  'content':
                      'Since Monty is in a glazed ceramic pot and had 2 Still Damp snoozes, let the top 2 inches dry completely before watering again.',
                },
              },
            ],
          }),
          200,
        );
      });

      final fixedNow = DateTime.utc(2026, 6, 15, 10, 30);
      final service = BotanistChatService(
        openRouterService: OpenRouterService(
          httpClient: mockClient,
          keyStore: store,
        ),
        clock: () => fixedNow,
      );

      const context = PlantDoctorContext(
        plantId: 4,
        nickname: 'Monty',
        speciesName: 'Monstera deliciosa',
        potMaterial: PotMaterial.ceramic,
        potSizeInches: 8,
        hasDrainage: true,
        soilMixName: 'Chunky Aroid Mix',
        spaceName: 'South Veranda',
        lightLevel: LightLevel.brightIndirect,
        measuredLux: 4500,
        recentCareSummary: 'Watered 5 days ago',
        stillDampCount: 2,
      );

      final history = [
        BotanistChatMessage(
          role: BotanistChatMessage.roleUser,
          content: 'Why is Monty dropping a lower leaf?',
          timestamp: fixedNow.subtract(const Duration(minutes: 2)),
        ),
        BotanistChatMessage(
          role: BotanistChatMessage.roleAssistant,
          content: 'Check soil moisture first to rule out lingering wetness.',
          timestamp: fixedNow.subtract(const Duration(minutes: 1)),
          modelUsed: 'openrouter/free',
        ),
      ];

      final reply = await service.ask(
        question: 'Should I water today or wait?',
        history: history,
        plantContext: context,
      );

      final messages = capturedBody['messages'] as List<dynamic>;
      final systemText = (messages[0] as Map<String, dynamic>)['content'] as String;
      final userText = (messages[1] as Map<String, dynamic>)['content'] as String;

      expect(systemText, contains('Monty (Monstera deliciosa)'));
      expect(systemText, contains('Chunky Aroid Mix'));
      expect(systemText, contains('4500 lux measured'));
      expect(systemText, contains('Still Damp'));

      expect(userText, contains('Why is Monty dropping a lower leaf?'));
      expect(userText, contains('Should I water today or wait?'));

      expect(reply.role, BotanistChatMessage.roleAssistant);
      expect(reply.isAssistant, isTrue);
      expect(reply.isUser, isFalse);
      expect(reply.isOfflineFallback, isFalse);
      expect(reply.modelUsed, 'google/gemma-3-27b-it:free');
      expect(reply.timestamp, fixedNow);
      expect(reply.content, contains('Still Damp'));
    });

    test('handles blank question locally without calling OpenRouter', () async {
      var httpCalls = 0;
      final service = BotanistChatService(
        openRouterService: OpenRouterService(
          httpClient: MockClient((_) async {
            httpCalls++;
            return http.Response('{}', 200);
          }),
          keyStore: _MemorySecureKeyStore(),
        ),
      );

      final reply = await service.ask(question: '   ');
      expect(httpCalls, 0);
      expect(reply.isAssistant, isTrue);
      expect(reply.isOfflineFallback, isTrue);
      expect(reply.content, isNotEmpty);
    });
  });

  group('BotanistChatService deterministic offline fallbacks', () {
    test('falls back cleanly when API key is missing, 401, 429, or timed out', () async {
      final store = _MemorySecureKeyStore();

      // Missing API key
      final missingSvc = BotanistChatService(
        openRouterService: OpenRouterService(
          httpClient: MockClient((_) async => http.Response('{}', 200)),
          keyStore: store,
        ),
      );
      final missingReply = await missingSvc.ask(
        question: 'Is this safe for my cat?',
        plantContext: const PlantDoctorContext(
          nickname: 'Monty',
          speciesName: 'Monstera deliciosa',
        ),
      );
      expect(missingReply.isOfflineFallback, isTrue);
      expect(missingReply.modelUsed, isNull);
      expect(missingReply.content, contains('Cats: Toxic'));
      expect(missingReply.content, contains('calcium oxalate'));

      await store.write(
        OpenRouterService.secureApiKeyStorageKey,
        'sk-or-v1-key',
      );

      // 401 Unauthorized
      final unauthSvc = BotanistChatService(
        openRouterService: OpenRouterService(
          httpClient: MockClient((_) async => http.Response('Unauthorized', 401)),
          keyStore: store,
        ),
      );
      final unauthReply = await unauthSvc.ask(
        question: 'What light does my snake plant need?',
      );
      expect(unauthReply.isOfflineFallback, isTrue);
      expect(unauthReply.content, contains('401'));
      expect(unauthReply.content, contains('Light'));

      // 429 Rate Limit
      final rateSvc = BotanistChatService(
        openRouterService: OpenRouterService(
          httpClient: MockClient((_) async => http.Response('Rate limit', 429)),
          keyStore: store,
        ),
      );
      final rateReply = await rateSvc.ask(
        question: 'I see fine webbing under leaves on my plant',
      );
      expect(rateReply.isOfflineFallback, isTrue);
      expect(rateReply.content, contains('Spider Mites'));
      expect(rateReply.content, contains('Quarantine recommended'));

      // Timeout
      final timeoutSvc = BotanistChatService(
        openRouterService: OpenRouterService(
          httpClient: MockClient((_) => Completer<http.Response>().future),
          keyStore: store,
          timeout: const Duration(milliseconds: 20),
        ),
      );
      final timeoutReply = await timeoutSvc.ask(
        question: 'How do I propagate my golden pothos?',
      );
      expect(timeoutReply.isOfflineFallback, isTrue);
      expect(timeoutReply.content, contains('Propagation'));
      expect(timeoutReply.content, contains('Pothos'));
    });

    test('incorporates PlantDoctorContext drainage, Still Damp, and Lux checks offline', () {
      final waterReply = BotanistChatService.buildOfflineReply(
        question: 'When should I water next?',
        plantContext: const PlantDoctorContext(
          nickname: 'Cal',
          speciesName: 'Goeppertia orbifolia',
          potMaterial: PotMaterial.ceramic,
          hasDrainage: false,
          stillDampCount: 3,
          recentCareSummary: 'Snoozed Still Damp yesterday',
        ),
      );
      expect(waterReply, contains('no drainage hole'));
      expect(waterReply, contains('3 recent "Still Damp" snoozes'));
      expect(waterReply, contains('Snoozed Still Damp yesterday'));

      final lowLuxReply = BotanistChatService.buildOfflineReply(
        question: 'Does this window have enough light?',
        plantContext: const PlantDoctorContext(
          nickname: 'Monty',
          speciesName: 'Monstera deliciosa',
          measuredLux: 350,
          lightLevel: LightLevel.low,
        ),
      );
      expect(lowLuxReply, contains('350 lux'));
      expect(lowLuxReply, contains('below'));

      final soilReply = BotanistChatService.buildOfflineReply(
        question: 'What soil mix should I use when repotting?',
        plantContext: const PlantDoctorContext(
          nickname: 'Monty',
          speciesName: 'Monstera deliciosa',
          potMaterial: PotMaterial.terracotta,
        ),
      );
      expect(soilReply, contains('Chunky Aroid Mix'));
      expect(soilReply, contains('Terracotta'));
    });
  });
}
