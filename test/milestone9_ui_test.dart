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
import 'package:leafia/core/services/openrouter_service.dart';
import 'package:leafia/core/services/photo_storage_service.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:leafia/data/providers/database_providers.dart';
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
  final fixedNow = DateTime(2026, 12, 28, 11, 30);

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

  Future<int> seedPlantWithContext(AppDatabase db) async {
    final spaceId = await db.spacesDao.createSpace(
      SpacesCompanion.insert(
        name: 'South Veranda',
        lightLevel: LightLevel.brightIndirect,
        measuredLux: const Value(3200),
      ),
    );
    final mixId = await db
        .into(db.soilMixes)
        .insert(
          SoilMixesCompanion.insert(
            name: 'Chunky Aroid Mix',
            notes: const Value('Bark, perlite, coco coir'),
          ),
        );
    final plantId = await db.plantsDao.createPlant(
      PlantsCompanion.insert(
        nickname: 'Monty',
        speciesName: 'Monstera deliciosa',
        spaceId: spaceId,
        potMaterial: PotMaterial.terracotta,
        potSizeInches: const Value(8),
        hasDrainage: const Value(true),
        wateringMethod: WateringMethod.topWater,
        soilMixId: Value(mixId),
        status: const Value(PlantStatus.thriving),
      ),
    );
    await db.careDao.createSchedule(
      CareSchedulesCompanion.insert(
        plantId: plantId,
        taskType: CareTaskType.water,
        intervalDays: 7,
        nextDueAt: DateTime(2026, 12, 30),
      ),
    );
    return plantId;
  }

  group('Milestone 9 Sick Plant Doctor, Health History & AI Botanist tests', () {
    testWidgets(
      'PlantDoctorScreen offline symptom checker saves diagnosis, starts treatment schedule, and quarantines plant',
      timeout: const Timeout(Duration(seconds: 25)),
      (WidgetTester tester) async {
        final db = createMemoryDb();
        final keyStore = _MemorySecureKeyStore();
        final openRouter = OpenRouterService(
          httpClient: MockClient((_) async => http.Response('{}', 500)),
          keyStore: keyStore,
        );

        try {
          final plantId = await tester.runAsync(() => seedPlantWithContext(db));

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
          container.read(routerProvider).go('/tools/doctor?plantId=$plantId');
          await flushDb(tester);

          expect(find.text('Sick Plant Doctor'), findsOneWidget);
          expect(
            find.byKey(const ValueKey('doctor-symptom-checker-card')),
            findsOneWidget,
          );

          // Select Visible Pests -> Fine webbing under leaves (Spider Mites).
          final pestsChip = find.byKey(
            const ValueKey('doctor-part-pestsVisible'),
          );
          await tester.scrollUntilVisible(
            pestsChip,
            200,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.tap(pestsChip);
          await tester.pumpAndSettle();

          final webbingChip = find.byKey(
            const ValueKey('doctor-symptom-fine-webbing-under-leaves'),
          );
          await tester.ensureVisible(webbingChip);
          await tester.tap(webbingChip);
          await tester.pumpAndSettle();

          // Scroll to top diagnosis candidate (Spider Mites).
          final topCard = find.byKey(const ValueKey('doctor-candidate-card-0'));
          await tester.scrollUntilVisible(
            topCard,
            240,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          expect(find.textContaining('Spider Mites'), findsWidgets);

          // 1-tap Save to Health History.
          final saveBtn = find.byKey(const ValueKey('doctor-save-diagnosis-0'));
          await tester.scrollUntilVisible(
            saveBtn,
            200,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.ensureVisible(saveBtn);
          await tester.pumpAndSettle();
          await tester.tap(saveBtn);
          await flushDb(tester);

          final diagnoses = await tester.runAsync(
            () => db.healthDiagnosesDao.watchDiagnosesForPlant(plantId!).first,
          );
          expect(diagnoses, hasLength(1));
          expect(diagnoses!.single.diagnosisTitle, contains('Spider Mites'));
          expect(diagnoses.single.status, HealthDiagnosisStatus.active);

          // Dismiss snackbar before tapping Start Treatment.
          await tester.pump(const Duration(seconds: 5));
          await tester.pumpAndSettle();

          // 1-tap Start Treatment schedule.
          final treatBtn = find.byKey(
            const ValueKey('doctor-start-treatment-0'),
          );
          await tester.ensureVisible(treatBtn);
          await tester.pumpAndSettle();
          await tester.tap(treatBtn);
          await flushDb(tester);

          final schedules = await tester.runAsync(
            () => db.careDao.watchSchedulesForPlant(plantId!).first,
          );
          expect(
            schedules!.any((s) => s.taskType == CareTaskType.treatment),
            isTrue,
          );

          // Dismiss snackbar before tapping Quarantine.
          await tester.pump(const Duration(seconds: 5));
          await tester.pumpAndSettle();

          // 1-tap Quarantine Plant.
          final quarantineBtn = find.byKey(
            const ValueKey('doctor-quarantine-0'),
          );
          await tester.ensureVisible(quarantineBtn);
          await tester.pumpAndSettle();
          await tester.tap(quarantineBtn);
          await flushDb(tester);

          final plants = await tester.runAsync(
            () => db.plantsDao.watchAllPlants().first,
          );
          final updatedPlant = plants!.firstWhere((p) => p.id == plantId);
          expect(updatedPlant.status, PlantStatus.quarantined);
        } finally {
          await teardownApp(tester, db);
        }
      },
    );

    testWidgets(
      'PlantDoctorScreen AI leaf photo scan uses mocked OpenRouter + fake picker and saves photo diagnosis',
      timeout: const Timeout(Duration(seconds: 25)),
      (WidgetTester tester) async {
        final db = createMemoryDb();
        final tempDir = Directory.systemTemp.createTempSync(
          'leafia_m9_doctor_photo_',
        );
        final keyStore = _MemorySecureKeyStore();
        await keyStore.write(
          OpenRouterService.secureApiKeyStorageKey,
          'sk-or-v1-doctor-key',
        );

        String? capturedRequestBody;
        final mockClient = MockClient((request) async {
          capturedRequestBody = request.body;
          return http.Response(
            jsonEncode({
              'model': 'openrouter/free',
              'choices': [
                {
                  'message': {
                    'content': jsonEncode({
                      'candidates': [
                        {
                          'id': 'ai-leaf-spot',
                          'title': 'Fungal Leaf Spot',
                          'cause_category': 'fungal',
                          'severity': 'moderate',
                          'confidence_percent': 88,
                          'summary':
                              'Dark circular lesions with yellow halos on lower foliage.',
                          'treatment_steps': [
                            'Prune heavily spotted leaves with sanitized shears.',
                            'Keep foliage dry and improve veranda airflow.',
                          ],
                          'prevention_advice':
                              'Water at the soil line in the morning.',
                          'recommend_quarantine': true,
                          'recommended_treatment_interval_days': 4,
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
          final plantId = await tester.runAsync(() => seedPlantWithContext(db));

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
          container.read(routerProvider).go('/tools/doctor?plantId=$plantId');
          await flushDb(tester);

          // Switch to Leaf Photo AI mode.
          await tester.tap(find.byKey(const ValueKey('doctor-mode-photo')));
          await tester.pumpAndSettle();

          // Take photo via fake picker -> calls mocked OpenRouter.
          final takePhotoBtn = find.byKey(
            const ValueKey('doctor-take-photo-button'),
          );
          await tester.scrollUntilVisible(
            takePhotoBtn,
            240,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          await tester.tap(takePhotoBtn);
          await flushDb(tester);

          expect(capturedRequestBody, isNotNull);
          expect(capturedRequestBody, contains('Monstera deliciosa'));
          expect(capturedRequestBody, contains('data:image/jpeg;base64,'));

          final topCard = find.byKey(const ValueKey('doctor-candidate-card-0'));
          await tester.scrollUntilVisible(
            topCard,
            240,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();

          expect(find.text('Fungal Leaf Spot'), findsOneWidget);
          expect(find.text('88%'), findsOneWidget);

          // Save AI photo diagnosis to Drift and verify photoPath persisted.
          final saveBtn = find.byKey(const ValueKey('doctor-save-diagnosis-0'));
          await tester.scrollUntilVisible(
            saveBtn,
            200,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.ensureVisible(saveBtn);
          await tester.pumpAndSettle();
          await tester.tap(saveBtn);
          List<HealthDiagnose> diagnoses = const [];
          for (var attempt = 0; attempt < 30 && diagnoses.isEmpty; attempt++) {
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 100)),
            );
            await tester.pumpAndSettle();
            diagnoses =
                await tester.runAsync(
                  () => db.healthDiagnosesDao
                      .watchDiagnosesForPlant(plantId!)
                      .first,
                ) ??
                const [];
          }
          expect(diagnoses, hasLength(1));
          expect(diagnoses.single.diagnosisTitle, 'Fungal Leaf Spot');
          expect(diagnoses.single.photoPath, isNotNull);
        } finally {
          await teardownApp(tester, db);
          if (tempDir.existsSync()) {
            tempDir.deleteSync(recursive: true);
          }
        }
      },
    );

    testWidgets(
      'PlantPassportScreen HealthDiagnosticsCard updates status Active -> Monitoring -> Recovered, confirms delete, and opens Doctor & Botanist routes',
      timeout: const Timeout(Duration(seconds: 25)),
      (WidgetTester tester) async {
        final db = createMemoryDb();
        final keyStore = _MemorySecureKeyStore();
        final openRouter = OpenRouterService(
          httpClient: MockClient((_) async => http.Response('{}', 500)),
          keyStore: keyStore,
        );

        try {
          late int plantId;
          late int diagnosisId;
          await tester.runAsync(() async {
            plantId = await seedPlantWithContext(db);
            diagnosisId = await db.healthDiagnosesDao.createDiagnosis(
              HealthDiagnosesCompanion.insert(
                plantId: plantId,
                diagnosisTitle: 'Overwatering / Root Rot',
                causeCategory: const Value('watering'),
                severity: const Value('high'),
                symptomSummary: const Value(
                  'Lower leaves yellowing and soil stays wet.',
                ),
                treatmentPlan: const Value(
                  '1. Inspect roots.\n2. Repot into dry chunky mix.',
                ),
                status: const Value(HealthDiagnosisStatus.active),
                diagnosedAt: Value(fixedNow),
              ),
            );
          });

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
          container.read(routerProvider).go('/plants/$plantId');
          await flushDb(tester);

          // Scroll down to Health & Diagnostics section.
          final diagCard = find.byKey(
            ValueKey('health-diagnosis-card-$diagnosisId'),
          );
          await tester.scrollUntilVisible(
            diagCard,
            260,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();

          expect(find.text('Health & Diagnostics'), findsOneWidget);
          expect(find.text('1 active'), findsOneWidget);
          expect(find.text('Overwatering / Root Rot'), findsOneWidget);

          // Update status Active -> Monitoring.
          final monitoringChip = find.byKey(
            ValueKey('health-status-$diagnosisId-monitoring'),
          );
          await tester.scrollUntilVisible(
            monitoringChip,
            200,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          await tester.tap(monitoringChip);
          await flushDb(tester);

          var list = await tester.runAsync(
            () => db.healthDiagnosesDao.watchDiagnosesForPlant(plantId).first,
          );
          var updated = list!.firstWhere((d) => d.id == diagnosisId);
          expect(updated.status, HealthDiagnosisStatus.monitoring);
          expect(updated.resolvedAt, isNull);

          // Update status Monitoring -> Recovered.
          final recoveredChip = find.byKey(
            ValueKey('health-status-$diagnosisId-recovered'),
          );
          await tester.ensureVisible(recoveredChip);
          await tester.pumpAndSettle();
          await tester.tap(recoveredChip);
          await flushDb(tester);

          list = await tester.runAsync(
            () => db.healthDiagnosesDao.watchDiagnosesForPlant(plantId).first,
          );
          updated = list!.firstWhere((d) => d.id == diagnosisId);
          expect(updated.status, HealthDiagnosisStatus.recovered);
          expect(updated.resolvedAt, isNotNull);

          // Delete diagnosis with confirmation dialog.
          final deleteBtn = find.byKey(ValueKey('health-delete-$diagnosisId'));
          await tester.scrollUntilVisible(
            deleteBtn,
            -180,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          await tester.tap(deleteBtn);
          await tester.pumpAndSettle();

          expect(find.text('Delete Diagnosis?'), findsOneWidget);
          await tester.tap(find.text('Delete'));
          await flushDb(tester);

          final remaining = await tester.runAsync(
            () => db.healthDiagnosesDao.watchDiagnosesForPlant(plantId).first,
          );
          expect(remaining, isEmpty);
          expect(
            find.byKey(const ValueKey('health-empty-state')),
            findsOneWidget,
          );

          // Tap Diagnose -> opens /tools/doctor?plantId=<id>.
          final diagnoseBtn = find.byKey(
            const ValueKey('health-diagnose-button'),
          );
          await tester.ensureVisible(diagnoseBtn);
          await tester.pumpAndSettle();
          await tester.tap(diagnoseBtn);
          await flushDb(tester);

          expect(find.text('Sick Plant Doctor'), findsOneWidget);

          // Pop back to Plant Passport and tap Ask Botanist -> /tools/botanist?plantId=<id>.
          await tester.tap(find.byKey(const ValueKey('doctor-back-button')));
          await flushDb(tester);

          final askBotanistBtn = find.byKey(
            const ValueKey('health-ask-botanist-button'),
          );
          await tester.ensureVisible(askBotanistBtn);
          await tester.pumpAndSettle();
          await tester.tap(askBotanistBtn);
          await flushDb(tester);

          expect(find.text('AI Botanist'), findsOneWidget);
          expect(
            find.byKey(const ValueKey('botanist-context-summary')),
            findsOneWidget,
          );
        } finally {
          await teardownApp(tester, db);
        }
      },
    );

    testWidgets(
      'ToolsHubScreen links to Doctor & Botanist, and BotanistChatScreen supports plant-scoped AI reply + zero-key offline fallback tip',
      timeout: const Timeout(Duration(seconds: 25)),
      (WidgetTester tester) async {
        final db = createMemoryDb();
        final keyStore = _MemorySecureKeyStore();
        await keyStore.write(
          OpenRouterService.secureApiKeyStorageKey,
          'sk-or-v1-botanist-key',
        );

        String? capturedBotanistBody;
        final mockClient = MockClient((request) async {
          capturedBotanistBody = request.body;
          return http.Response(
            jsonEncode({
              'model': 'openrouter/free',
              'choices': [
                {
                  'message': {
                    'content':
                        'Monty is thriving in terracotta with Chunky Aroid Mix. Wait until the top 2 inches feel dry before watering.',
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

        try {
          final plantId = await tester.runAsync(() => seedPlantWithContext(db));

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

          // Verify Tools Hub has both Sick Plant Doctor and AI Botanist cards.
          expect(
            find.byKey(const ValueKey('tool-card-doctor')),
            findsOneWidget,
          );
          expect(
            find.byKey(const ValueKey('tool-card-botanist')),
            findsOneWidget,
          );

          // Open AI Botanist from Tools Hub.
          await tester.tap(find.byKey(const ValueKey('tool-card-botanist')));
          await flushDb(tester);

          expect(find.text('AI Botanist'), findsOneWidget);

          // Select Monty plant context chip.
          final plantChip = find.byKey(
            ValueKey('botanist-plant-chip-$plantId'),
          );
          await tester.ensureVisible(plantChip);
          await tester.tap(plantChip);
          await flushDb(tester);

          expect(
            find.byKey(const ValueKey('botanist-context-summary')),
            findsOneWidget,
          );
          expect(find.textContaining('Monstera deliciosa'), findsWidgets);

          // Ask question with mocked OpenRouter reply.
          await tester.enterText(
            find.byKey(const ValueKey('botanist-input-field')),
            'How often should I water Monty?',
          );
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const ValueKey('botanist-send-button')));
          await flushDb(tester);

          expect(capturedBotanistBody, isNotNull);
          expect(capturedBotanistBody, contains('Chunky Aroid Mix'));
          expect(
            find.textContaining('Wait until the top 2 inches feel dry'),
            findsOneWidget,
          );

          // Clear API key to exercise zero-key deterministic offline fallback tip.
          await tester.runAsync(
            () => keyStore.delete(OpenRouterService.secureApiKeyStorageKey),
          );

          await tester.enterText(
            find.byKey(const ValueKey('botanist-input-field')),
            'Why are leaves yellowing?',
          );
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const ValueKey('botanist-send-button')));
          await flushDb(tester);

          expect(find.text('Offline Tip'), findsOneWidget);
        } finally {
          await teardownApp(tester, db);
        }
      },
    );
  });
}
