import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/providers/database_providers.dart';
import 'package:leafia/main.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('LeafiaApp renders cream canvas and 4-tab shell navigation', (
    WidgetTester tester,
  ) async {
    final db = AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          todayClockProvider.overrideWithValue(
            () => DateTime(2026, 12, 10, 9, 0),
          ),
        ],
        child: const LeafiaApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Verify Leafwise Botanical cream canvas background.
    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(scaffold.backgroundColor, LeafiaColors.creamCanvas);

    // Verify Today tab is active initially and all 4 tab labels render.
    expect(find.text('Good Morning'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('My Plants'), findsOneWidget);
    expect(find.text('Propagate'), findsOneWidget);
    expect(find.text('Recipes'), findsOneWidget);

    // Navigate to My Plants tab.
    await tester.tap(find.text('My Plants'));
    await tester.pumpAndSettle();
    expect(find.text('0 Potted'), findsOneWidget);

    // Navigate to Propagate tab.
    await tester.tap(find.text('Propagate'));
    await tester.pumpAndSettle();
    expect(find.text('Propagation Station'), findsOneWidget);

    // Navigate to Recipes tab.
    await tester.tap(find.text('Recipes'));
    await tester.pumpAndSettle();
    expect(find.text('Mixes & Nutrition'), findsOneWidget);

    // Return to Today tab.
    await tester.tap(find.text('Today'));
    await tester.pumpAndSettle();
    expect(find.text('Good Morning'), findsOneWidget);

    // Unmount ProviderScope so Drift stream subscriptions cancel before closing db.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await db.close();
  });
}
