import 'dart:async';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leafia/app/router.dart';
import 'package:leafia/core/services/light_meter_service.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:leafia/data/providers/database_providers.dart';
import 'package:leafia/data/providers/tools_providers.dart';
import 'package:leafia/main.dart';
import 'package:material_ui/material_ui.dart';

class _FakeLightMeterSource implements LightMeterSource {
  _FakeLightMeterSource({required this.available});

  final bool available;
  final StreamController<double> controller =
      StreamController<double>.broadcast();

  @override
  Future<bool> hasSensor() async => available;

  @override
  Stream<double> watchLux() => controller.stream;

  Future<void> dispose() => controller.close();
}

void main() {
  final fixedNow = DateTime(2026, 12, 28, 10, 0);

  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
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

  Future<void> pumpRoute(
    WidgetTester tester, {
    required AppDatabase db,
    required LightMeterSource source,
    required String route,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          todayClockProvider.overrideWithValue(() => fixedNow),
          lightMeterSourceProvider.overrideWithValue(source),
        ],
        child: const LeafiaApp(),
      ),
    );
    await flushDb(tester);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(LeafiaApp)),
    );
    container.read(routerProvider).go(route);
    await flushDb(tester);
  }

  group('Milestone 7 Light Meter & Tools Hub widget tests', () {
    testWidgets(
      'streams live sensor Lux, completes 3s stability average hold, and saves reading to Space',
      timeout: const Timeout(Duration(seconds: 20)),
      (WidgetTester tester) async {
        final db = createMemoryDb();
        final fakeSource = _FakeLightMeterSource(available: true);
        try {
          late int spaceId;
          await tester.runAsync(() async {
            spaceId = await db.spacesDao.createSpace(
              SpacesCompanion.insert(
                name: 'Shaded Veranda',
                lightLevel: LightLevel.low,
                airflowNote: const Value('High Airflow'),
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
          });

          await pumpRoute(
            tester,
            db: db,
            source: fakeSource,
            route: '/tools/light-meter',
          );

          expect(find.text('Light Meter'), findsOneWidget);
          expect(find.text('Live Sensor'), findsOneWidget);

          // Push live Lux readings in the Bright Indirect band.
          fakeSource.controller.add(4800);
          await tester.pumpAndSettle();

          expect(find.text('4,800 lux'), findsOneWidget);
          expect(find.textContaining('Bright Indirect'), findsWidgets);

          // Start 3-second stability hold and feed steady samples.
          await tester.tap(
            find.byKey(const ValueKey('light-meter-hold-steady-button')),
          );
          await tester.pump(const Duration(milliseconds: 500));
          fakeSource.controller.add(5200);
          await tester.pump(const Duration(milliseconds: 2600));
          await tester.pumpAndSettle();

          // Reading should now be locked after 3 seconds.
          expect(find.text('3s Average Locked'), findsOneWidget);
          expect(
            find.byKey(const ValueKey('light-meter-resume-live-button')),
            findsOneWidget,
          );

          // Save locked reading to "Shaded Veranda" (updating lightLevel too).
          await tester.tap(
            find.byKey(const ValueKey('light-meter-save-space-button')),
          );
          await tester.pumpAndSettle();

          expect(find.text('Save Reading to Space'), findsOneWidget);
          await tester.tap(
            find.byKey(const ValueKey('save-lux-confirm-button')),
          );
          await flushDb(tester);

          final updatedSpace = await tester.runAsync(
            () => db.spacesDao.getSpaceById(spaceId),
          );
          expect(updatedSpace, isNotNull);
          expect(updatedSpace!.measuredLux, isNotNull);
          expect(updatedSpace.measuredLux!, greaterThanOrEqualTo(4800));
          expect(updatedSpace.lightLevel, LightLevel.brightIndirect);
        } finally {
          await fakeSource.dispose();
          await teardownApp(tester, db);
        }
      },
    );

    testWidgets(
      'falls back to manual Lux slider when no hardware sensor exists and updates Best Plants for This Spot',
      timeout: const Timeout(Duration(seconds: 20)),
      (WidgetTester tester) async {
        final db = createMemoryDb();
        final noSensorSource = _FakeLightMeterSource(available: false);
        try {
          await pumpRoute(
            tester,
            db: db,
            source: noSensorSource,
            route: '/tools/light-meter',
          );

          expect(find.text('Manual Lux'), findsOneWidget);
          expect(
            find.byKey(const ValueKey('light-meter-manual-card')),
            findsOneWidget,
          );

          // Tap the Low 250 lux preset.
          final preset250 = find.byKey(const ValueKey('lux-preset-250'));
          await tester.ensureVisible(preset250);
          await tester.pumpAndSettle();
          await tester.tap(preset250);
          await tester.pumpAndSettle();

          // Scroll back to top so the SolarLuxDial is in viewport.
          await tester.drag(
            find.byType(CustomScrollView).first,
            const Offset(0, 500),
          );
          await tester.pumpAndSettle();

          expect(find.text('250 lux'), findsOneWidget);
          expect(find.textContaining('Low Light'), findsWidgets);

          // Filter to Pet-Safe and verify Cast Iron Plant is listed.
          final petSafeFilter = find.byKey(
            const ValueKey('light-meter-pet-safe-filter'),
          );
          await tester.ensureVisible(petSafeFilter);
          await tester.pumpAndSettle();
          await tester.tap(petSafeFilter);
          await tester.pumpAndSettle();

          await tester.scrollUntilVisible(
            find.text('Cast Iron Plant'),
            220,
            scrollable: find.byType(Scrollable).first,
          );
          expect(find.text('Cast Iron Plant'), findsOneWidget);
        } finally {
          await noSensorSource.dispose();
          await teardownApp(tester, db);
        }
      },
    );

    testWidgets(
      'Botanical Tools Hub navigates to Light Meter cleanly',
      timeout: const Timeout(Duration(seconds: 20)),
      (WidgetTester tester) async {
        final db = createMemoryDb();
        final noSensorSource = _FakeLightMeterSource(available: false);
        try {
          await pumpRoute(
            tester,
            db: db,
            source: noSensorSource,
            route: '/tools',
          );

          expect(find.text('Botanical Tools'), findsOneWidget);
          expect(
            find.byKey(const ValueKey('tool-card-light-meter')),
            findsOneWidget,
          );

          await tester.tap(find.byKey(const ValueKey('tool-card-light-meter')));
          await flushDb(tester);

          expect(find.text('Light Meter'), findsOneWidget);
        } finally {
          await noSensorSource.dispose();
          await teardownApp(tester, db);
        }
      },
    );
  });
}
