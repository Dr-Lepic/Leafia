import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:leafia/core/services/backup_service.dart';
import 'package:leafia/core/services/openrouter_service.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:path/path.dart' as p;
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
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('OpenRouterService config & model fallback', () {
    test('buildFallbackModels defaults to openrouter/free and appends fallback for custom slugs', () {
      expect(
        OpenRouterService.buildFallbackModels(null),
        ['openrouter/free'],
      );
      expect(
        OpenRouterService.buildFallbackModels('openrouter/free'),
        ['openrouter/free'],
      );
      expect(
        OpenRouterService.buildFallbackModels('nvidia/nemotron-3.5-super-vl:free'),
        ['nvidia/nemotron-3.5-super-vl:free', 'openrouter/free'],
      );
    });

    test('persists API key in SecureKeyStore and model slug in SharedPreferences', () async {
      final store = _MemorySecureKeyStore();
      final service = OpenRouterService(keyStore: store);

      var config = await service.loadConfig();
      expect(config.hasApiKey, isFalse);
      expect(config.normalizedModelSlug, 'openrouter/free');

      await service.saveApiKey('sk-or-v1-secret-1234567890');
      await service.saveModelSlug('google/gemma-3-27b-it:free');

      config = await service.loadConfig();
      expect(config.hasApiKey, isTrue);
      expect(config.maskedApiKey, 'sk-or-••••7890');
      expect(config.normalizedModelSlug, 'google/gemma-3-27b-it:free');

      await service.saveApiKey(null);
      config = await service.loadConfig();
      expect(config.hasApiKey, isFalse);
    });
  });

  group('OpenRouterService HTTP requests & error handling', () {
    test('chatCompletion sends required headers, fallback models, and base64 JPEG data URI', () async {
      final store = _MemorySecureKeyStore();
      await store.write(
        OpenRouterService.secureApiKeyStorageKey,
        'sk-or-v1-testkey999',
      );

      late http.Request capturedRequest;
      late Map<String, dynamic> capturedBody;

      final mockClient = MockClient((request) async {
        capturedRequest = request;
        capturedBody = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({
            'model': 'nvidia/nemotron-3.5-super-vl:free',
            'choices': [
              {
                'message': {'content': '{"candidates": []}'},
              },
            ],
          }),
          200,
        );
      });

      final service = OpenRouterService(
        httpClient: mockClient,
        keyStore: store,
      );
      await service.saveModelSlug('nvidia/nemotron-3.5-super-vl:free');

      final sampleBytes = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 1, 2, 3]);
      final result = await service.chatCompletion(
        systemPrompt: 'Botanist system prompt',
        userPrompt: 'Identify this plant',
        imageBytes: sampleBytes,
      );

      expect(
        capturedRequest.url.toString(),
        'https://openrouter.ai/api/v1/chat/completions',
      );
      expect(
        capturedRequest.headers['Authorization'],
        'Bearer sk-or-v1-testkey999',
      );
      expect(capturedRequest.headers['HTTP-Referer'], 'https://leafia.app');
      expect(capturedRequest.headers['X-Title'], 'Leafia');

      expect(
        capturedBody['models'],
        ['nvidia/nemotron-3.5-super-vl:free', 'openrouter/free'],
      );
      expect(capturedBody['route'], 'fallback');

      final messages = capturedBody['messages'] as List<dynamic>;
      final userMessage = messages[1] as Map<String, dynamic>;
      final parts = userMessage['content'] as List<dynamic>;
      final imagePart = parts[1] as Map<String, dynamic>;
      final imageUrl =
          (imagePart['image_url'] as Map<String, dynamic>)['url'] as String;
      expect(imageUrl, startsWith('data:image/jpeg;base64,'));

      expect(result.modelUsed, 'nvidia/nemotron-3.5-super-vl:free');
      expect(result.content, '{"candidates": []}');
    });

    test('classifies missing key, 401 unauthorized, 429 rate-limited, and timeout', () async {
      final store = _MemorySecureKeyStore();

      // Missing API key
      final missingKeyService = OpenRouterService(
        httpClient: MockClient((_) async => http.Response('{}', 200)),
        keyStore: store,
      );
      await expectLater(
        () => missingKeyService.chatCompletion(
          systemPrompt: 'sys',
          userPrompt: 'usr',
        ),
        throwsA(
          isA<OpenRouterException>().having(
            (e) => e.kind,
            'kind',
            OpenRouterErrorKind.missingApiKey,
          ),
        ),
      );

      await store.write(
        OpenRouterService.secureApiKeyStorageKey,
        'sk-or-v1-badkey',
      );

      // 401 Unauthorized
      final unauthService = OpenRouterService(
        httpClient: MockClient((_) async => http.Response('Unauthorized', 401)),
        keyStore: store,
      );
      await expectLater(
        () => unauthService.chatCompletion(
          systemPrompt: 'sys',
          userPrompt: 'usr',
        ),
        throwsA(
          isA<OpenRouterException>().having(
            (e) => e.kind,
            'kind',
            OpenRouterErrorKind.unauthorized,
          ),
        ),
      );

      // 429 Rate Limited
      final rateLimitService = OpenRouterService(
        httpClient: MockClient((_) async => http.Response('Too Many Requests', 429)),
        keyStore: store,
      );
      await expectLater(
        () => rateLimitService.chatCompletion(
          systemPrompt: 'sys',
          userPrompt: 'usr',
        ),
        throwsA(
          isA<OpenRouterException>().having(
            (e) => e.kind,
            'kind',
            OpenRouterErrorKind.rateLimited,
          ),
        ),
      );

      // Timeout
      final timeoutService = OpenRouterService(
        httpClient: MockClient((_) => Completer<http.Response>().future),
        keyStore: store,
        timeout: const Duration(milliseconds: 20),
      );
      await expectLater(
        () => timeoutService.chatCompletion(
          systemPrompt: 'sys',
          userPrompt: 'usr',
        ),
        throwsA(
          isA<OpenRouterException>().having(
            (e) => e.kind,
            'kind',
            OpenRouterErrorKind.timeout,
          ),
        ),
      );
    });

    test('fetchFreeVisionModels filters strictly to free prompt + image input and pins openrouter/free', () async {
      final mockClient = MockClient((request) async {
        expect(request.url.toString(), 'https://openrouter.ai/api/v1/models');
        return http.Response(
          jsonEncode({
            'data': [
              {
                'id': 'paid/vision-model',
                'name': 'Paid Vision Model',
                'pricing': {'prompt': '0.002', 'completion': '0.006'},
                'architecture': {
                  'input_modalities': ['text', 'image'],
                },
              },
              {
                'id': 'free/text-only:free',
                'name': 'Free Text Only',
                'pricing': {'prompt': '0', 'completion': '0'},
                'architecture': {
                  'input_modalities': ['text'],
                },
              },
              {
                'id': 'google/gemma-3-27b-it:free',
                'name': 'Gemma 3 27B Vision (Free)',
                'context_length': 131072,
                'pricing': {'prompt': '0', 'completion': '0'},
                'architecture': {
                  'input_modalities': ['text', 'image'],
                },
              },
              {
                'id': 'nvidia/nemotron-3.5-super-vl:free',
                'name': 'Nemotron 3.5 Super VL (Free)',
                'context_length': 65536,
                'pricing': {'prompt': '0.0', 'completion': '0'},
                'architecture': {'modality': 'text+image->text'},
              },
            ],
          }),
          200,
        );
      });

      final service = OpenRouterService(
        httpClient: mockClient,
        keyStore: _MemorySecureKeyStore(),
      );

      final models = await service.fetchFreeVisionModels();
      expect(models.first.id, 'openrouter/free');
      expect(models.first.isAutoRouter, isTrue);

      final ids = models.map((m) => m.id).toList();
      expect(
        ids,
        [
          'openrouter/free',
          'google/gemma-3-27b-it:free',
          'nvidia/nemotron-3.5-super-vl:free',
        ],
      );
      expect(ids, isNot(contains('paid/vision-model')));
      expect(ids, isNot(contains('free/text-only:free')));
    });

    test('testConnection verifies key validity via /api/v1/auth/key', () async {
      final store = _MemorySecureKeyStore();
      await store.write(
        OpenRouterService.secureApiKeyStorageKey,
        'sk-or-v1-valid',
      );

      final okService = OpenRouterService(
        httpClient: MockClient((request) async {
          expect(request.url.toString(), 'https://openrouter.ai/api/v1/auth/key');
          return http.Response(
            jsonEncode({
              'data': {'label': 'Leafia Phone', 'is_free_tier': true},
            }),
            200,
          );
        }),
        keyStore: store,
      );

      final ok = await okService.testConnection();
      expect(ok.ok, isTrue);
      expect(ok.keyLabel, 'Leafia Phone');
      expect(ok.isFreeTier, isTrue);
      expect(ok.message, contains('Connected'));

      final badService = OpenRouterService(
        httpClient: MockClient((_) async => http.Response('Unauthorized', 401)),
        keyStore: store,
      );
      final bad = await badService.testConnection();
      expect(bad.ok, isFalse);
      expect(bad.message, contains('401'));
    });

    test('OpenRouter API key is strictly excluded from exported ZIP backups', () async {
      const secretKey = 'sk-or-v1-DO-NOT-EXPORT-999999';
      final store = _MemorySecureKeyStore();
      final openRouter = OpenRouterService(keyStore: store);
      await openRouter.saveApiKey(secretKey);

      final tempDir = await Directory.systemTemp.createTemp('leafia_sec_test_');
      final dbFile = File(p.join(tempDir.path, 'leafia_db.sqlite'));
      final db = AppDatabase(NativeDatabase(dbFile));
      try {
        final spaceId = await db.spacesDao.createSpace(
          SpacesCompanion.insert(
            name: 'Veranda',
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

        final backupService = BackupService(
          documentsDirectoryProvider: () async => tempDir,
          databaseFileResolver: () async => dbFile,
        );
        final exportResult = await backupService.exportBackup(db: db);

        final rawZipBytes = await exportResult.zipFile.readAsBytes();
        final decodedArchive = ZipDecoder().decodeBytes(rawZipBytes);
        for (final entry in decodedArchive.files) {
          if (!entry.isFile) continue;
          final text = latin1.decode(entry.content);
          expect(text.contains(secretKey), isFalse);
        }
      } finally {
        await db.close();
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      }
    });
  });
}
