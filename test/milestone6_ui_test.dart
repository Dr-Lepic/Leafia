import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leafia/app/router.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:leafia/data/providers/database_providers.dart';
import 'package:leafia/main.dart';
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
    required String route,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          todayClockProvider.overrideWithValue(() => fixedNow),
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

  group('Milestone 6 UI widget tests', () {
    testWidgets(
      'Encyclopedia browser searches, filters by Pet-Safe and Fits My Space, and navigates to Species Detail',
      timeout: const Timeout(Duration(seconds: 20)),
      (WidgetTester tester) async {
        final db = createMemoryDb();
        try {
          await tester.runAsync(() async {
            await db.spacesDao.createSpace(
              SpacesCompanion.insert(
                name: 'Dim Study Corner',
                lightLevel: LightLevel.low,
              ),
            );
          });

          await pumpRoute(tester, db: db, route: '/explore');

          expect(find.text('Plant Encyclopedia'), findsOneWidget);
          expect(find.byKey(const ValueKey('encyclopedia-result-count')), findsOneWidget);

          // Toggle Pet-Safe filter
          await tester.tap(find.byKey(const ValueKey('filter-pet-safe')));
          await tester.pumpAndSettle();
          expect(find.text('Monstera Deliciosa'), findsNothing);

          // Toggle Fits My Space (Low Light + Pet-Safe -> Cast Iron Plant)
          await tester.tap(find.byKey(const ValueKey('filter-fits-my-space')));
          await tester.pumpAndSettle();
          expect(find.text('Cast Iron Plant'), findsOneWidget);

          // Open Cast Iron Plant detail screen
          await tester.tap(find.text('Cast Iron Plant'));
          await flushDb(tester);

          expect(find.text('Aspidistra elatior'), findsOneWidget);
          expect(find.text('Family: Asparagaceae'), findsOneWidget);
          expect(find.text('Ideal Care Profile'), findsOneWidget);

          // Scroll to Toxicity Checker & verify Cats / Dogs / Humans Safe
          await tester.scrollUntilVisible(
            find.byKey(const ValueKey('species-toxicity-card')),
            240,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          expect(find.text('Toxicity Checker'), findsOneWidget);
          expect(find.text('Cats'), findsOneWidget);
          expect(find.text('Dogs'), findsOneWidget);
          expect(find.text('Humans'), findsOneWidget);
          expect(find.text('Safe'), findsNWidgets(3));
        } finally {
          await teardownApp(tester, db);
        }
      },
    );

    testWidgets(
      'Species Detail saves to Wishlist and My Plants Wishlist adopts plant with pre-filled AddEditPlantSheet',
      timeout: const Timeout(Duration(seconds: 20)),
      (WidgetTester tester) async {
        final db = createMemoryDb();
        try {
          late int verandaId;
          await tester.runAsync(() async {
            verandaId = await db.spacesDao.createSpace(
              SpacesCompanion.insert(
                name: 'Shaded Veranda',
                lightLevel: LightLevel.brightIndirect,
              ),
            );
          });

          // 1. Open Species Detail for Monstera Thai Constellation and save to Wishlist
          await pumpRoute(
            tester,
            db: db,
            route: '/explore/monstera_thai_constellation',
          );

          await tester.tap(
            find.byKey(const ValueKey('species-save-wishlist-button')),
          );
          await tester.pumpAndSettle();

          expect(
            find.byKey(const ValueKey('save-wishlist-button')),
            findsOneWidget,
          );
          await tester.tap(find.text('Must-Have'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Shaded Veranda • Fits'));
          await tester.pumpAndSettle();
          await tester.enterText(
            find.byKey(const ValueKey('wishlist-notes-field')),
            'Check Sunday plant market',
          );
          await tester.tap(find.byKey(const ValueKey('save-wishlist-button')));
          await flushDb(tester);

          expect(find.text('In Wishlist'), findsOneWidget);

          final savedWishes = (await tester.runAsync(
            () => db.wishlistDao.watchAllWishlistItems().first,
          ))!;
          expect(savedWishes, hasLength(1));
          expect(savedWishes.single.commonName, 'Monstera Thai Constellation');
          expect(savedWishes.single.targetSpaceId, verandaId);
          expect(savedWishes.single.priority, WishlistPriority.high.value);

          // 2. Navigate to My Plants and verify Wishlist section + 1-tap Adopt
          final container = ProviderScope.containerOf(
            tester.element(find.byType(LeafiaApp)),
          );
          container.read(routerProvider).go('/plants');
          await flushDb(tester);

          await tester.scrollUntilVisible(
            find.text('Adopted! Move to My Plants'),
            240,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();

          expect(find.text('Wishlist'), findsOneWidget);
          expect(find.text('Monstera Thai Constellation'), findsOneWidget);
          expect(find.text('Must-Have'), findsOneWidget);
          expect(find.text('Shaded Veranda • Ideal light'), findsOneWidget);

          // Tap Adopted! Move to My Plants -> launches pre-filled AddEditPlantSheet
          await tester.tap(find.text('Adopted! Move to My Plants'));
          await tester.pump(const Duration(seconds: 5));
          await tester.pumpAndSettle();

          expect(find.text('Add Plant'), findsWidgets);
          await tester.tap(find.byKey(const ValueKey('save-plant-button')));
          await flushDb(tester);

          // Plant was created in Drift and wishlist item was automatically removed.
          final plants = (await tester.runAsync(
            () => db.plantsDao.watchAllPlants().first,
          ))!;
          expect(plants, hasLength(1));
          expect(plants.single.nickname, 'Monstera Thai Constellation');
          expect(plants.single.spaceId, verandaId);

          final remainingWishes = (await tester.runAsync(
            () => db.wishlistDao.watchAllWishlistItems().first,
          ))!;
          expect(remainingWishes, isEmpty);
        } finally {
          await teardownApp(tester, db);
        }
      },
    );

    testWidgets(
      'Side-by-Side Compare displays 2 species, switches Plant B via picker, and swaps slots',
      timeout: const Timeout(Duration(seconds: 20)),
      (WidgetTester tester) async {
        final db = createMemoryDb();
        try {
          await pumpRoute(
            tester,
            db: db,
            route: '/explore/compare?a=monstera_deliciosa&b=spider_plant',
          );

          expect(find.text('Compare Plants'), findsOneWidget);
          expect(find.text('Monstera Deliciosa'), findsOneWidget);
          expect(find.text('Spider Plant'), findsOneWidget);
          expect(find.text('Pet & Human Safety'), findsOneWidget);

          // Switch Plant B to ZZ Plant via picker sheet
          await tester.tap(find.byKey(const ValueKey('compare-slot-b')));
          await tester.pumpAndSettle();

          expect(find.text('Choose Second Plant'), findsOneWidget);
          await tester.enterText(
            find.byKey(const ValueKey('compare-picker-search')),
            'ZZ Plant',
          );
          await tester.pumpAndSettle();

          await tester.tap(find.text('Zamioculcas zamiifolia'));
          await tester.pumpAndSettle();

          expect(find.text('ZZ Plant'), findsOneWidget);
          expect(find.text('Every 14d'), findsOneWidget);

          // Swap plants
          await tester.tap(find.byTooltip('Swap plants'));
          await tester.pumpAndSettle();

          final slotAText = tester.widget<Text>(
            find
                .descendant(
                  of: find.byKey(const ValueKey('compare-slot-a')),
                  matching: find.text('ZZ Plant'),
                )
                .first,
          );
          expect(slotAText.data, 'ZZ Plant');
        } finally {
          await teardownApp(tester, db);
        }
      },
    );

    testWidgets(
      'Plant Passport upgraded Toxicity chip and card open Cats / Dogs / Humans breakdown sheet',
      timeout: const Timeout(Duration(seconds: 20)),
      (WidgetTester tester) async {
        final db = createMemoryDb();
        try {
          late int plantId;
          await tester.runAsync(() async {
            final spaceId = await db.spacesDao.createSpace(
              SpacesCompanion.insert(
                name: 'Veranda',
                lightLevel: LightLevel.brightIndirect,
              ),
            );
            plantId = await db.plantsDao.createPlant(
              PlantsCompanion.insert(
                spaceId: spaceId,
                nickname: 'Monstera Adansonii',
                speciesName: 'Monstera adansonii',
                potMaterial: PotMaterial.terracotta,
                wateringMethod: WateringMethod.topWater,
                petSafe: const Value(false),
              ),
            );
          });

          await pumpRoute(tester, db: db, route: '/plants/$plantId');

          // Compact Toxicity card renders Cats / Dogs / Humans pills
          expect(
            find.byKey(const ValueKey('passport-toxicity-card')),
            findsOneWidget,
          );
          expect(find.text('Cats'), findsOneWidget);
          expect(find.text('Dogs'), findsOneWidget);
          expect(find.text('Humans'), findsOneWidget);

          // Tapping the upgraded pet-safety chip opens the detailed breakdown sheet
          await tester.tap(
            find.byKey(const ValueKey('passport-pet-safety-chip')),
          );
          await tester.pumpAndSettle();

          expect(find.text('Cats, Dogs & Humans Breakdown'), findsOneWidget);
          expect(
            find.text('Insoluble calcium oxalate crystals'),
            findsOneWidget,
          );
          expect(find.text('Compound'), findsOneWidget);
          expect(find.text('Symptoms'), findsOneWidget);
        } finally {
          await teardownApp(tester, db);
        }
      },
    );

    testWidgets(
      'Wishlist delete requires confirmation dialog before removing item',
      timeout: const Timeout(Duration(seconds: 20)),
      (WidgetTester tester) async {
        final db = createMemoryDb();
        try {
          await tester.runAsync(() async {
            await db.wishlistDao.createWishlistItem(
              WishlistItemsCompanion.insert(
                speciesKey: const Value('prayer_plant'),
                commonName: 'Prayer Plant',
                speciesName: 'Maranta leuconeura',
              ),
            );
          });

          await pumpRoute(tester, db: db, route: '/plants');

          await tester.scrollUntilVisible(
            find.byTooltip('Delete Prayer Plant'),
            220,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();

          await tester.tap(find.byTooltip('Delete Prayer Plant'));
          await tester.pumpAndSettle();

          expect(find.text('Remove from Wishlist?'), findsOneWidget);

          // Cancel keeps item
          await tester.tap(find.text('Cancel'));
          await tester.pumpAndSettle();
          var items = (await tester.runAsync(
            () => db.wishlistDao.watchAllWishlistItems().first,
          ))!;
          expect(items, hasLength(1));

          // Confirm removes item
          await tester.tap(find.byTooltip('Delete Prayer Plant'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Remove'));
          await flushDb(tester);

          items = (await tester.runAsync(
            () => db.wishlistDao.watchAllWishlistItems().first,
          ))!;
          expect(items, isEmpty);
        } finally {
          await teardownApp(tester, db);
        }
      },
    );
  });
}
