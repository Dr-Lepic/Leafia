import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image_picker/image_picker.dart';
import 'package:leafia/app/router.dart';
import 'package:leafia/core/services/backup_service.dart';
import 'package:leafia/core/services/openrouter_service.dart';
import 'package:leafia/core/services/photo_storage_service.dart';
import 'package:leafia/core/services/weather_daylight_service.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:leafia/data/providers/database_providers.dart';
import 'package:leafia/data/providers/settings_providers.dart';
import 'package:leafia/data/providers/tools_providers.dart';
import 'package:leafia/main.dart';
import 'package:material_ui/material_ui.dart';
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
  final fixedNow = DateTime(2026, 12, 28, 11, 0);

  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  AppDatabase createMemoryDb() {
    return AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
  }

  Future<void> flushDb(WidgetTester tester) async {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 60)),
    );
    await tester.pumpAndSettle();
  }

  Future<void> teardownApp(WidgetTester tester, AppDatabase db) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.runAsync(() => db.close());
  }

  group('Milestone 8 OpenRouter Settings & FloraLens Scanner widget tests', () {
    testWidgets(
      'Settings OpenRouter section saves key, browses free vision models, tests connection, and confirms key removal',
      timeout: const Timeout(Duration(seconds: 20)),
      (WidgetTester tester) async {
        final db = createMemoryDb();
        final tempDir = Directory.systemTemp.createTempSync(
          'leafia_m8_settings_',
        );
        final keyStore = _MemorySecureKeyStore();
        final mockClient = MockClient((request) async {
          if (request.url.path.endsWith('/auth/key')) {
            return http.Response(
              jsonEncode({
                'data': {'label': 'My Plant Phone', 'is_free_tier': true},
              }),
              200,
            );
          }
          if (request.url.path.endsWith('/models')) {
            return http.Response(
              jsonEncode({
                'data': [
                  {
                    'id': 'nvidia/nemotron-3.5-super-vl:free',
                    'name': 'Nemotron 3.5 Super VL (Free)',
                    'context_length': 65536,
                    'pricing': {'prompt': '0', 'completion': '0'},
                    'architecture': {
                      'input_modalities': ['text', 'image'],
                    },
                  },
                ],
              }),
              200,
            );
          }
          return http.Response('{}', 404);
        });

        final openRouter = OpenRouterService(
          httpClient: mockClient,
          keyStore: keyStore,
        );
        final backupService = BackupService(
          documentsDirectoryProvider: () async => tempDir,
          clock: () => fixedNow,
        );
        final weatherService = WeatherDaylightService(
          httpClient: MockClient((_) async => http.Response('{}', 500)),
          clock: () => fixedNow,
        );

        try {
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                appDatabaseProvider.overrideWithValue(db),
                todayClockProvider.overrideWithValue(() => fixedNow),
                backupServiceProvider.overrideWithValue(backupService),
                weatherDaylightServiceProvider.overrideWithValue(weatherService),
                secureKeyStoreProvider.overrideWithValue(keyStore),
                openRouterServiceProvider.overrideWithValue(openRouter),
              ],
              child: const LeafiaApp(),
            ),
          );
          await flushDb(tester);

          final container = ProviderScope.containerOf(
            tester.element(find.byType(LeafiaApp)),
          );
          container.read(routerProvider).go('/settings');
          await flushDb(tester);

          // Scroll to the OpenRouter Settings card.
          await tester.scrollUntilVisible(
            find.byKey(const ValueKey('openrouter-api-key-field')),
            260,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();

          expect(find.text('AI & Scanner (OpenRouter)'), findsOneWidget);

          // Enter and save API key.
          await tester.enterText(
            find.byKey(const ValueKey('openrouter-api-key-field')),
            'sk-or-v1-livekey9876',
          );
          final saveBtn = find.byKey(
            const ValueKey('openrouter-save-key-button'),
          );
          await tester.ensureVisible(saveBtn);
          await tester.tap(saveBtn);
          await flushDb(tester);

          expect(
            find.byKey(const ValueKey('openrouter-saved-key-banner')),
            findsOneWidget,
          );
          expect(find.textContaining('sk-or-••••9876'), findsOneWidget);

          // Test Connection.
          final testBtn = find.byKey(
            const ValueKey('openrouter-test-connection-button'),
          );
          await tester.ensureVisible(testBtn);
          await tester.tap(testBtn);
          await flushDb(tester);

          expect(
            find.byKey(const ValueKey('openrouter-test-result-banner')),
            findsOneWidget,
          );
          expect(find.textContaining('Connected to OpenRouter'), findsOneWidget);

          // Browse Free Vision Models and pick Nemotron.
          final browseBtn = find.byKey(
            const ValueKey('openrouter-browse-models-button'),
          );
          await tester.ensureVisible(browseBtn);
          await tester.tap(browseBtn);
          await flushDb(tester);

          expect(find.text('Free Vision Models'), findsOneWidget);
          final nemotronOption = find.byKey(
            const ValueKey(
              'free-model-option-nvidia/nemotron-3.5-super-vl:free',
            ),
          );
          expect(nemotronOption, findsOneWidget);
          await tester.tap(nemotronOption);
          await flushDb(tester);

          final savedConfig = await openRouter.loadConfig();
          expect(
            savedConfig.normalizedModelSlug,
            'nvidia/nemotron-3.5-super-vl:free',
          );

          // Remove key with confirmation dialog.
          final clearBtn = find.byKey(
            const ValueKey('openrouter-clear-key-button'),
          );
          await tester.ensureVisible(clearBtn);
          await tester.pumpAndSettle();
          await tester.tap(clearBtn);
          await tester.pumpAndSettle();

          expect(find.text('Remove OpenRouter API Key?'), findsOneWidget);
          await tester.tap(
            find.byKey(const ValueKey('openrouter-confirm-clear-key')),
          );
          await flushDb(tester);

          expect(
            find.byKey(const ValueKey('openrouter-saved-key-banner')),
            findsNothing,
          );
        } finally {
          await teardownApp(tester, db);
          if (tempDir.existsSync()) {
            tempDir.deleteSync(recursive: true);
          }
        }
      },
    );

    testWidgets(
      'PlantScannerScreen runs AI photo scan, displays toxicity warning, and adds identified plant to My Plants & Wishlist',
      timeout: const Timeout(Duration(seconds: 25)),
      (WidgetTester tester) async {
        final db = createMemoryDb();
        final tempDir = Directory.systemTemp.createTempSync(
          'leafia_m8_scan_',
        );
        final keyStore = _MemorySecureKeyStore();
        await keyStore.write(
          OpenRouterService.secureApiKeyStorageKey,
          'sk-or-v1-testscanner',
        );

        final mockClient = MockClient((_) async {
          return http.Response(
            jsonEncode({
              'model': 'openrouter/free',
              'choices': [
                {
                  'message': {
                    'content': jsonEncode({
                      'candidates': [
                        {
                          'common_name': 'Monstera Deliciosa',
                          'species_name': 'Monstera deliciosa',
                          'confidence_percent': 95,
                          'reasoning': 'Distinctive fenestrated heart leaves.',
                        },
                        {
                          'common_name': 'Golden Pothos',
                          'species_name': 'Epipremnum aureum',
                          'confidence_percent': 58,
                        },
                      ],
                    }),
                  },
                },
              ],
            }),
            200,
          );
        });

        final openRouter = OpenRouterService(
          httpClient: mockClient,
          keyStore: keyStore,
        );
        final photoStorage = PhotoStorageService(
          documentsDirectoryProvider: () async => tempDir,
          enableCompression: false,
        );

        try {
          await tester.runAsync(() async {
            await db.spacesDao.createSpace(
              SpacesCompanion.insert(
                name: 'Bright Living Room',
                lightLevel: LightLevel.brightIndirect,
              ),
            );
          });

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                appDatabaseProvider.overrideWithValue(db),
                todayClockProvider.overrideWithValue(() => fixedNow),
                photoStorageServiceProvider.overrideWithValue(photoStorage),
                secureKeyStoreProvider.overrideWithValue(keyStore),
                openRouterServiceProvider.overrideWithValue(openRouter),
                scannerPhotoPickerProvider.overrideWithValue(
                  (ImageSource source) async => (
                    bytes: Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xD9]),
                    filePath: null,
                  ),
                ),
              ],
              child: const LeafiaApp(),
            ),
          );
          await flushDb(tester);

          final container = ProviderScope.containerOf(
            tester.element(find.byType(LeafiaApp)),
          );
          container.read(routerProvider).go('/tools/identify');
          await flushDb(tester);

          expect(find.text('Identify Plant'), findsOneWidget);
          expect(find.text('AI Ready'), findsOneWidget);

          // Capture photo -> triggers OpenRouter identification.
          await tester.tap(
            find.byKey(const ValueKey('scanner-take-photo-button')),
          );
          await flushDb(tester);

          // Top candidate card rendered with 95% confidence and Toxicity Warning banner.
          final topCard = find.byKey(const ValueKey('id-candidate-card-0'));
          await tester.scrollUntilVisible(
            topCard,
            240,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();

          expect(find.text('Monstera Deliciosa'), findsOneWidget);
          expect(find.text('95%'), findsOneWidget);
          expect(find.textContaining('Toxicity Warning'), findsWidgets);

          // Tap 1-tap Save to Wishlist on top candidate.
          final saveWishlistBtn = find.byKey(
            const ValueKey('id-save-wishlist-0'),
          );
          await tester.ensureVisible(saveWishlistBtn);
          await tester.pumpAndSettle();
          await tester.tap(saveWishlistBtn);
          await flushDb(tester);

          final confirmWishlistBtn = find.byKey(
            const ValueKey('save-wishlist-button'),
          );
          await tester.ensureVisible(confirmWishlistBtn);
          await tester.pumpAndSettle();
          await tester.tap(confirmWishlistBtn);
          await flushDb(tester);

          final wishlist = await tester.runAsync(
            () => db.wishlistDao.watchAllWishlistItems().first,
          );
          expect(wishlist, hasLength(1));
          expect(wishlist!.single.commonName, 'Monstera Deliciosa');

          // Dismiss the floating snackbar so it does not obscure the card button.
          await tester.pump(const Duration(seconds: 5));
          await tester.pumpAndSettle();

          // Tap 1-tap Add to My Plants on top candidate -> pre-filled AddEditPlantSheet.
          final addPlantBtn = find.byKey(const ValueKey('id-add-plant-0'));
          await tester.ensureVisible(addPlantBtn);
          await tester.pumpAndSettle();
          await tester.tap(addPlantBtn);
          await tester.pump();

          final savePlantBtn = find.byKey(
            const ValueKey('save-plant-button'),
          );
          for (
            var attempt = 0;
            attempt < 10 && savePlantBtn.evaluate().isEmpty;
            attempt++
          ) {
            await flushDb(tester);
          }

          // Verify prefilled form and save into Drift.
          expect(savePlantBtn, findsOneWidget);
          await tester.tap(savePlantBtn);
          await flushDb(tester);

          final plants = await tester.runAsync(
            () => db.plantsDao.watchAllPlants().first,
          );
          expect(plants, hasLength(1));
          expect(plants!.single.speciesName, 'Monstera deliciosa');
          expect(plants.single.coverPhotoPath, isNotNull);
        } finally {
          await teardownApp(tester, db);
          if (tempDir.existsSync()) {
            tempDir.deleteSync(recursive: true);
          }
        }
      },
    );

    testWidgets(
      'PlantScannerScreen Offline Visual Matcher works with zero API key and Tools Hub links to scanner',
      timeout: const Timeout(Duration(seconds: 20)),
      (WidgetTester tester) async {
        final db = createMemoryDb();
        final keyStore = _MemorySecureKeyStore();
        final openRouter = OpenRouterService(
          httpClient: MockClient((_) async => http.Response('{}', 500)),
          keyStore: keyStore,
        );

        try {
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                appDatabaseProvider.overrideWithValue(db),
                todayClockProvider.overrideWithValue(() => fixedNow),
                secureKeyStoreProvider.overrideWithValue(keyStore),
                openRouterServiceProvider.overrideWithValue(openRouter),
              ],
              child: const LeafiaApp(),
            ),
          );
          await flushDb(tester);

          final container = ProviderScope.containerOf(
            tester.element(find.byType(LeafiaApp)),
          );
          container.read(routerProvider).go('/tools');
          await flushDb(tester);

          // Navigate from Tools Hub to Identify Plant.
          await tester.tap(find.byKey(const ValueKey('tool-card-identify')));
          await flushDb(tester);

          expect(
            find.byKey(const ValueKey('scanner-no-key-banner')),
            findsOneWidget,
          );

          // Switch to Offline Matcher mode.
          await tester.tap(find.byKey(const ValueKey('scanner-mode-offline')));
          await tester.pumpAndSettle();

          // Filter Split/Holes + Trailing/Vining -> Monstera Adansonii.
          final splitChip = find.byKey(
            const ValueKey('leaf-shape-fenestratedSplit'),
          );
          await tester.ensureVisible(splitChip);
          await tester.tap(splitChip);
          await tester.pumpAndSettle();

          final trailingChip = find.byKey(
            const ValueKey('growth-habit-trailingClimbing'),
          );
          await tester.ensureVisible(trailingChip);
          await tester.tap(trailingChip);
          await tester.pumpAndSettle();

          await tester.scrollUntilVisible(
            find.text('Monstera Adansonii'),
            240,
            scrollable: find.byType(Scrollable).first,
          );
          expect(find.text('Monstera Adansonii'), findsOneWidget);
        } finally {
          await teardownApp(tester, db);
        }
      },
    );
  });
}
