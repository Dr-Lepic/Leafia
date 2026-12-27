import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/core/widgets/tactile_button.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/providers/database_providers.dart';
import 'package:leafia/data/seed/demo_seed.dart';
import 'package:leafia/features/recipes/recipes_screen.dart';
import 'package:leafia/features/recipes/widgets/animated_ratio_bar.dart';
import 'package:leafia/features/recipes/widgets/feeding_log_card.dart';
import 'package:leafia/features/recipes/widgets/fertilizer_card.dart';
import 'package:leafia/features/recipes/widgets/soil_mix_card.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final fixedNow = DateTime(2026, 12, 10, 9, 30);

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

  Widget buildRecipesTestApp(
    AppDatabase db, {
    bool disableAnimations = false,
  }) {
    return ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        todayClockProvider.overrideWithValue(() => fixedNow),
      ],
      child: MaterialApp(
        theme: LeafiaTheme.light(),
        builder: (context, child) {
          if (!disableAnimations) return child!;
          return MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: child!,
          );
        },
        home: const Scaffold(
          backgroundColor: LeafiaColors.creamCanvas,
          body: RecipesScreen(),
        ),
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

  group('RecipesScreen Milestone 4 widget tests', () {
    testWidgets(
      'renders seeded Soil Mixes with plant counts, AnimatedRatioBar, 2-column ingredients, settings snackbar, and View all switch',
      timeout: const Timeout(Duration(seconds: 15)),
      (WidgetTester tester) async {
        final db = createMemoryDb();
        try {
          await tester.runAsync(
            () => DemoSeed.seedSampleData(db, now: fixedNow),
          );

          await tester.pumpWidget(buildRecipesTestApp(db));
          await flushDb(tester);

          expect(find.text('Mixes & Nutrition'), findsOneWidget);
          expect(find.text('Soil Mixes'), findsOneWidget);
          expect(find.text('Fertilizers'), findsOneWidget);
          expect(find.text('New Soil Recipe'), findsOneWidget);

          // 2 seeded soil mix cards with AnimatedRatioBar and usage counts
          expect(find.byType(SoilMixCard), findsNWidgets(2));
          expect(find.byType(AnimatedRatioBar), findsNWidgets(2));
          expect(find.text('Chunky Aroid Mix'), findsOneWidget);
          expect(find.text('Used by 5 plants'), findsOneWidget);
          expect(find.text('Succulent & Desert Mix'), findsOneWidget);
          expect(find.text('Used by 0 plants'), findsOneWidget);

          // 2-column ingredient legend on Chunky Aroid Mix
          expect(find.text('40% Coco Peat'), findsOneWidget);
          expect(find.text('25% Vermicompost'), findsOneWidget);
          expect(find.text('20% Wood Charcoal'), findsOneWidget);
          expect(find.text('15% Coarse Sand'), findsOneWidget);

          final cocoRect = tester.getRect(find.text('40% Coco Peat'));
          final vermiRect = tester.getRect(find.text('25% Vermicompost'));
          expect(cocoRect.top, closeTo(vermiRect.top, 2.0));
          expect(vermiRect.left, greaterThan(cocoRect.left));

          // Settings icon navigates to Settings & Backup screen and back
          await tester.tap(find.byKey(const ValueKey('recipes-settings-button')));
          await tester.pump();
          await flushDb(tester);
          expect(find.text('Settings & Backup'), findsOneWidget);

          await tester.tap(find.byKey(const ValueKey('settings-back-button')));
          await tester.pumpAndSettle();
          expect(find.text('Mixes & Nutrition'), findsOneWidget);

          // Compact feeding log preview switches to Fertilizers tab on "View all"
          final viewAllFinder = find.byKey(
            const ValueKey('feeding-log-view-all'),
          );
          await tester.scrollUntilVisible(
            viewAllFinder,
            250,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          expect(find.byType(FeedingLogCard), findsOneWidget);
          expect(find.text('Monstera Adansonii'), findsOneWidget);

          await tester.tap(viewAllFinder);
          await tester.pumpAndSettle();
          expect(find.text('New Fertilizer'), findsOneWidget);
          expect(find.byType(FertilizerCard), findsNWidgets(2));
        } finally {
          await teardownApp(tester, db);
        }
      },
    );

    testWidgets(
      'SoilMixEditorSheet enforces exact 100% validation and persists valid mix to Drift',
      timeout: const Timeout(Duration(seconds: 15)),
      (WidgetTester tester) async {
        final db = createMemoryDb();
        try {
          await tester.pumpWidget(buildRecipesTestApp(db));
          await flushDb(tester);

          // Warm empty state when no mixes exist
          expect(find.text('No soil mixes saved yet'), findsOneWidget);

          // Open New Soil Recipe sheet
          await tester.tap(find.byKey(const ValueKey('new-soil-recipe-button')));
          await tester.pumpAndSettle();

          expect(find.text('New Soil Recipe'), findsNWidgets(2));
          expect(find.text('Total: 100%'), findsOneWidget);

          // Save is disabled when mix name & ingredient names are blank
          TactileButton saveButton() => tester.widget<TactileButton>(
            find.byKey(const ValueKey('save-soil-mix-button')),
          );
          expect(saveButton().onPressed, isNull);

          // Enter mix name and ingredient names, but break 100% total (60 + 25 = 85%)
          await tester.enterText(
            find.byKey(const ValueKey('soil-mix-name-field')),
            'Orchid Bark Blend',
          );
          await tester.enterText(
            find.byKey(const ValueKey('ingredient-name-0')),
            'Pine Bark',
          );
          await tester.enterText(
            find.byKey(const ValueKey('ingredient-name-1')),
            'Perlite',
          );
          await tester.enterText(
            find.byKey(const ValueKey('ingredient-pct-1')),
            '25',
          );
          await tester.pumpAndSettle();

          expect(find.text('Total: 85% (add 15%)'), findsOneWidget);
          expect(
            find.byKey(const ValueKey('soil-mix-validation-banner')),
            findsOneWidget,
          );
          expect(saveButton().onPressed, isNull);

          // Over 100% (60 + 55 = 115%) also stays disabled
          await tester.enterText(
            find.byKey(const ValueKey('ingredient-pct-1')),
            '55',
          );
          await tester.pumpAndSettle();
          expect(find.text('Total: 115% (remove 15%)'), findsOneWidget);
          expect(saveButton().onPressed, isNull);

          // Set back to exact 100% via Auto-balance button
          await tester.tap(find.byKey(const ValueKey('auto-balance-button')));
          await tester.pumpAndSettle();

          expect(find.text('Total: 100%'), findsOneWidget);
          expect(saveButton().onPressed, isNotNull);

          // Set exact 60 / 40 split for deterministic legend verification
          await tester.enterText(
            find.byKey(const ValueKey('ingredient-pct-0')),
            '60',
          );
          await tester.enterText(
            find.byKey(const ValueKey('ingredient-pct-1')),
            '40',
          );
          await tester.pumpAndSettle();

          expect(find.text('Total: 100%'), findsOneWidget);
          expect(saveButton().onPressed, isNotNull);

          // Scroll to and tap Save Recipe
          final saveFinder = find.byKey(const ValueKey('save-soil-mix-button'));
          await tester.ensureVisible(saveFinder);
          await tester.pumpAndSettle();
          await tester.tap(saveFinder);
          await flushDb(tester);

          // Verify persisted to Drift and rendered in UI
          expect(find.text('Orchid Bark Blend'), findsOneWidget);
          expect(find.text('60% Pine Bark'), findsOneWidget);
          expect(find.text('40% Perlite'), findsOneWidget);

          final savedMixes = await tester.runAsync(
            () => db.recipesDao.watchSoilMixesWithIngredients().first,
          );
          expect(savedMixes, hasLength(1));
          expect(savedMixes!.first.mix.name, 'Orchid Bark Blend');
          expect(savedMixes.first.ingredients, hasLength(2));
        } finally {
          await teardownApp(tester, db);
        }
      },
    );

    testWidgets(
      'editing and deleting a soil mix with confirmation dialog updates UI and DB',
      timeout: const Timeout(Duration(seconds: 15)),
      (WidgetTester tester) async {
        final db = createMemoryDb();
        try {
          await tester.runAsync(
            () => DemoSeed.seedSampleData(db, now: fixedNow),
          );

          await tester.pumpWidget(buildRecipesTestApp(db));
          await flushDb(tester);

          final initialMixes = await tester.runAsync(
            () => db.recipesDao.watchSoilMixesWithIngredients().first,
          );
          final aroidMix = initialMixes!.firstWhere(
            (m) => m.mix.name == 'Chunky Aroid Mix',
          );

          // Open edit sheet for Chunky Aroid Mix
          await tester.tap(
            find.byKey(ValueKey('edit-soil-mix-${aroidMix.mix.id}')),
          );
          await tester.pumpAndSettle();

          expect(find.text('Edit Soil Recipe'), findsOneWidget);
          await tester.enterText(
            find.byKey(const ValueKey('soil-mix-name-field')),
            'Tropical Aroid Blend',
          );
          await tester.pumpAndSettle();

          final saveFinder = find.byKey(const ValueKey('save-soil-mix-button'));
          await tester.ensureVisible(saveFinder);
          await tester.pumpAndSettle();
          await tester.tap(saveFinder);
          await flushDb(tester);

          expect(find.text('Tropical Aroid Blend'), findsOneWidget);
          expect(find.text('Chunky Aroid Mix'), findsNothing);

          // Re-open edit sheet and delete via confirmation dialog
          await tester.tap(
            find.byKey(ValueKey('edit-soil-mix-${aroidMix.mix.id}')),
          );
          await tester.pumpAndSettle();

          final deleteFinder = find.byKey(
            const ValueKey('delete-soil-mix-button'),
          );
          await tester.ensureVisible(deleteFinder);
          await tester.pumpAndSettle();
          await tester.tap(deleteFinder);
          await tester.pumpAndSettle();

          expect(find.text('Delete Soil Recipe?'), findsOneWidget);
          await tester.tap(find.text('Delete'));
          await flushDb(tester);

          expect(find.text('Tropical Aroid Blend'), findsNothing);
          final remaining = await tester.runAsync(
            () => db.recipesDao.watchSoilMixesWithIngredients().first,
          );
          expect(remaining, hasLength(1));
          expect(remaining!.first.mix.name, 'Succulent & Desert Mix');
        } finally {
          await teardownApp(tester, db);
        }
      },
    );

    testWidgets(
      'switching segmented toggle to Fertilizers shows fertilizer summaries and Recent Feeding Log',
      timeout: const Timeout(Duration(seconds: 15)),
      (WidgetTester tester) async {
        final db = createMemoryDb();
        try {
          await tester.runAsync(
            () => DemoSeed.seedSampleData(db, now: fixedNow),
          );

          await tester.pumpWidget(
            buildRecipesTestApp(db, disableAnimations: true),
          );
          await flushDb(tester);

          // Switch to Fertilizers tab
          await tester.tap(find.byKey(const ValueKey('recipes-tab-fertilizers')));
          await tester.pumpAndSettle();

          expect(find.text('New Fertilizer'), findsOneWidget);
          expect(find.byType(FertilizerCard), findsNWidgets(2));

          // Liquid Humus 15% card (0 plants, not applied yet)
          expect(find.text('Liquid Humus 15%'), findsOneWidget);
          expect(find.text('5ml/L'), findsOneWidget);
          expect(find.text('Used by 0 plants'), findsOneWidget);
          expect(find.text('Not applied yet'), findsOneWidget);
          expect(find.text('Organic root & soil booster'), findsOneWidget);

          // NPK 12-16-22 card (1 plant, Every 21d, Last applied 5d ago)
          expect(
            find.descendant(
              of: find.byType(FertilizerCard),
              matching: find.text('NPK 12-16-22'),
            ),
            findsNWidgets(2),
          );
          expect(find.text('1.5g/L'), findsOneWidget);
          expect(find.text('Used by 1 plant'), findsOneWidget);
          expect(find.text('Every 21d'), findsOneWidget);
          expect(find.text('Last applied 5d ago'), findsOneWidget);

          // Recent Feeding Log section
          final feedingLogFinder = find.byKey(
            const ValueKey('fertilizers-feeding-log'),
          );
          await tester.scrollUntilVisible(
            feedingLogFinder,
            250,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();

          expect(find.text('Recent Feeding Log'), findsOneWidget);
          expect(find.text('Monstera Adansonii'), findsOneWidget);
          expect(
            find.descendant(
              of: find.byType(FeedingLogCard),
              matching: find.text('NPK 12-16-22'),
            ),
            findsOneWidget,
          );
          expect(find.text('Dec 5'), findsOneWidget);
          expect(find.text('1.5g/L full feed'), findsOneWidget);
        } finally {
          await teardownApp(tester, db);
        }
      },
    );

    testWidgets(
      'creating and deleting a fertilizer with confirmation dialog persists to Drift',
      timeout: const Timeout(Duration(seconds: 15)),
      (WidgetTester tester) async {
        final db = createMemoryDb();
        try {
          await tester.pumpWidget(buildRecipesTestApp(db));
          await flushDb(tester);

          // Switch to Fertilizers tab (empty state)
          await tester.tap(find.byKey(const ValueKey('recipes-tab-fertilizers')));
          await tester.pumpAndSettle();

          expect(find.text('No fertilizers saved yet'), findsOneWidget);
          expect(find.text('No feeding logs yet'), findsOneWidget);

          // Open New Fertilizer sheet
          await tester.tap(find.byKey(const ValueKey('new-fertilizer-button')));
          await tester.pumpAndSettle();

          await tester.enterText(
            find.byKey(const ValueKey('fertilizer-name-field')),
            'Seaweed Kelp Extract',
          );
          await tester.enterText(
            find.byKey(const ValueKey('fertilizer-npk-field')),
            '1-0-4',
          );
          await tester.enterText(
            find.byKey(const ValueKey('fertilizer-dilution-field')),
            '2ml/L',
          );
          await tester.enterText(
            find.byKey(const ValueKey('fertilizer-notes-field')),
            'Gentle root tonic after repotting',
          );
          await tester.pumpAndSettle();

          await tester.tap(
            find.byKey(const ValueKey('save-fertilizer-button')),
          );
          await flushDb(tester);

          expect(find.text('Seaweed Kelp Extract'), findsOneWidget);
          expect(find.text('NPK 1-0-4'), findsOneWidget);
          expect(find.text('2ml/L'), findsOneWidget);
          expect(find.text('Gentle root tonic after repotting'), findsOneWidget);

          final saved = await tester.runAsync(
            () => db.recipesDao.watchAllFertilizers().first,
          );
          expect(saved, hasLength(1));
          expect(saved!.first.name, 'Seaweed Kelp Extract');
          expect(saved.first.npkRatio, '1-0-4');
          expect(saved.first.defaultDilution, '2ml/L');

          // Edit and delete with confirmation dialog
          await tester.tap(
            find.byKey(ValueKey('edit-fertilizer-${saved.first.id}')),
          );
          await tester.pumpAndSettle();

          expect(find.text('Edit Fertilizer'), findsOneWidget);
          final deleteFinder = find.byKey(
            const ValueKey('delete-fertilizer-button'),
          );
          await tester.ensureVisible(deleteFinder);
          await tester.pumpAndSettle();
          await tester.tap(deleteFinder);
          await tester.pumpAndSettle();

          expect(find.text('Delete Fertilizer?'), findsOneWidget);
          await tester.tap(find.text('Delete'));
          await flushDb(tester);

          expect(find.text('Seaweed Kelp Extract'), findsNothing);
          expect(find.text('No fertilizers saved yet'), findsOneWidget);

          final afterDelete = await tester.runAsync(
            () => db.recipesDao.watchAllFertilizers().first,
          );
          expect(afterDelete, isEmpty);
        } finally {
          await teardownApp(tester, db);
        }
      },
    );
  });
}
