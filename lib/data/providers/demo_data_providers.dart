import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:leafia/data/providers/database_providers.dart';
import 'package:leafia/data/seed/demo_seed.dart';

/// Tracks whether seeded demo garden items are currently present in SQLite and
/// coordinates seeding and selective demo-only clearing.
class DemoDataNotifier extends AsyncNotifier<DemoDataStatus> {
  @override
  Future<DemoDataStatus> build() async {
    final db = ref.watch(appDatabaseProvider);
    // Re-evaluate automatically when plants, spaces, or propagations change
    // (including direct `DemoSeed.seedSampleData` calls or manual deletions).
    ref.watch(
      plantSummariesStreamProvider.select((v) => v.asData?.value.length),
    );
    ref.watch(spacesStreamProvider.select((v) => v.asData?.value.length));
    ref.watch(propagationsStreamProvider.select((v) => v.asData?.value.length));
    return DemoSeed.inspectActiveDemoData(db);
  }

  /// Seeds Leafia's sample garden and refreshes [demoDataProvider].
  Future<bool> seedSampleData() async {
    final db = ref.read(appDatabaseProvider);
    final now = ref.read(todayClockProvider)();
    final seeded = await DemoSeed.seedSampleData(db, now: now);
    if (seeded) {
      state = AsyncData(await DemoSeed.inspectActiveDemoData(db));
    }
    return seeded;
  }

  /// Selectively deletes only tracked demo items, leaving all user-created
  /// records untouched, and clears stale space filters if needed.
  Future<DemoClearResult> clearDemoData() async {
    final db = ref.read(appDatabaseProvider);
    final result = await DemoSeed.clearDemoData(db);

    // Reset Today's selected space filter if the filtered demo space was removed.
    final selectedSpaceId = ref.read(selectedSpaceFilterProvider);
    if (selectedSpaceId != null) {
      final remainingSpaces = await db.select(db.spaces).get();
      final stillExists = remainingSpaces.any((s) => s.id == selectedSpaceId);
      if (!stillExists) {
        ref.read(selectedSpaceFilterProvider.notifier).selectSpace(null);
      }
    }

    state = const AsyncData(DemoDataStatus.none);
    return result;
  }
}

final demoDataProvider =
    AsyncNotifierProvider<DemoDataNotifier, DemoDataStatus>(
      DemoDataNotifier.new,
    );
