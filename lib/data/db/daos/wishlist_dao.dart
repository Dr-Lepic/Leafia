import 'package:drift/drift.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/db/tables/spaces.dart';
import 'package:leafia/data/db/tables/wishlist_items.dart';

part 'wishlist_dao.g.dart';

/// Wishlist item joined with its optional target microclimate space.
class WishlistItemWithSpace {
  const WishlistItemWithSpace({
    required this.item,
    this.targetSpace,
  });

  final WishlistItem item;
  final Space? targetSpace;
}

@DriftAccessor(tables: [WishlistItems, Spaces])
class WishlistDao extends DatabaseAccessor<AppDatabase>
    with _$WishlistDaoMixin {
  WishlistDao(super.db);

  Stream<List<WishlistItem>> watchAllWishlistItems() {
    return (select(wishlistItems)
          ..orderBy([
            (t) => OrderingTerm.desc(t.priority),
            (t) => OrderingTerm.desc(t.createdAt),
            (t) => OrderingTerm.desc(t.id),
          ]))
        .watch();
  }

  /// Reactive list of wishlist items joined with their optional target [Space].
  Stream<List<WishlistItemWithSpace>> watchWishlistItemsWithSpace() {
    final query = select(wishlistItems).join([
      leftOuterJoin(spaces, spaces.id.equalsExp(wishlistItems.targetSpaceId)),
    ])
      ..orderBy([
        OrderingTerm.desc(wishlistItems.priority),
        OrderingTerm.desc(wishlistItems.createdAt),
        OrderingTerm.desc(wishlistItems.id),
      ]);

    return query.watch().map((rows) {
      return rows.map((row) {
        return WishlistItemWithSpace(
          item: row.readTable(wishlistItems),
          targetSpace: row.readTableOrNull(spaces),
        );
      }).toList();
    });
  }

  /// Reactive set of saved encyclopedia `speciesKey`s for quick bookmark states.
  Stream<Set<String>> watchWishlistSpeciesKeys() {
    return watchAllWishlistItems().map((items) {
      return items
          .map((item) => item.speciesKey)
          .whereType<String>()
          .where((key) => key.isNotEmpty)
          .toSet();
    });
  }

  Future<WishlistItem?> getById(int id) {
    return (select(wishlistItems)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
  }

  Future<WishlistItem?> findBySpeciesKey(String speciesKey) {
    return (select(wishlistItems)
          ..where((t) => t.speciesKey.equals(speciesKey))
          ..limit(1))
        .getSingleOrNull();
  }

  Future<int> createWishlistItem(WishlistItemsCompanion entry) {
    return into(wishlistItems).insert(entry);
  }

  Future<bool> updateWishlistItemFields(
    int id,
    WishlistItemsCompanion entry,
  ) async {
    return (await (update(wishlistItems)..where((t) => t.id.equals(id)))
            .write(entry)) >
        0;
  }

  Future<int> deleteWishlistItem(int id) {
    return (delete(wishlistItems)..where((t) => t.id.equals(id))).go();
  }

  Future<int> deleteBySpeciesKey(String speciesKey) {
    return (delete(wishlistItems)
          ..where((t) => t.speciesKey.equals(speciesKey)))
        .go();
  }
}
