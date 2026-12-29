import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/core/widgets/tactile_button.dart';
import 'package:leafia/data/db/daos/wishlist_dao.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:leafia/data/providers/database_providers.dart';
import 'package:leafia/data/seed/plant_encyclopedia.dart';
import 'package:leafia/features/explore/widgets/save_wishlist_sheet.dart';
import 'package:leafia/features/plant_passport/widgets/plant_photo_box.dart';
import 'package:leafia/features/plants/widgets/add_edit_plant_sheet.dart';
import 'package:material_ui/material_ui.dart';

/// Wishlist section rendered inside `MyPlantsScreen`, allowing users to manage
/// desired plants with target Spaces and 1-tap "Adopted! Move to My Plants".
class WishlistSection extends ConsumerWidget {
  const WishlistSection({super.key});

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    WishlistItemWithSpace row,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove from Wishlist?'),
        content: Text(
          'Remove "${row.item.commonName}" from your wishlist? You can always add it again from the Encyclopedia.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              'Remove',
              style: LeafiaTypography.labelLg.copyWith(
                color: context.leafia.terracottaDeep,
              ),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    await ref.read(wishlistDaoProvider).deleteWishlistItem(row.item.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Removed ${row.item.commonName} from Wishlist'),
        ),
      );
  }

  Future<void> _adoptWishlistItem(
    BuildContext context,
    WidgetRef ref,
    WishlistItemWithSpace row,
  ) async {
    HapticFeedback.mediumImpact();
    final item = row.item;
    final entry = PlantEncyclopedia.findMatch(
      speciesKey: item.speciesKey,
      speciesName: item.speciesName,
      commonName: item.commonName,
    );

    final createdPlantId = await showAddEditPlantSheet(
      context,
      initialEncyclopediaEntry: entry,
      initialNickname: item.commonName,
      initialSpeciesName: item.speciesName,
      initialSpaceId: item.targetSpaceId,
      initialCoverPhotoPath: item.photoPath,
      initialNotes: item.notes,
    );

    if (createdPlantId == null) return;

    await ref.read(wishlistDaoProvider).deleteWishlistItem(item.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Adopted ${item.commonName} into My Plants!'),
        ),
      );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wishlistAsync = ref.watch(wishlistItemsWithSpaceStreamProvider);
    final items =
        wishlistAsync.asData?.value ?? const <WishlistItemWithSpace>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: LeafiaSpacing.gutterSm,
          runSpacing: LeafiaSpacing.gutterSm,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Wishlist', style: LeafiaTypography.headlineMd),
                const SizedBox(width: LeafiaSpacing.gutterSm),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: LeafiaSpacing.gutterSm,
                    vertical: LeafiaSpacing.gutterXs,
                  ),
                  decoration: BoxDecoration(
                    color: context.leafia.terracottaTint,
                    borderRadius: LeafiaRadii.borderFull,
                  ),
                  child: Text(
                    '${items.length}',
                    key: const ValueKey('wishlist-count-badge'),
                    style: LeafiaTypography.tabular(
                      LeafiaTypography.labelSm,
                    ).copyWith(color: context.leafia.onTerracottaTint),
                  ),
                ),
              ],
            ),
            Wrap(
              spacing: LeafiaSpacing.gutterSm,
              runSpacing: LeafiaSpacing.gutterXs,
              children: [
                TactileButton.subtle(
                  key: const ValueKey('wishlist-explore-button'),
                  label: 'Explore',
                  icon: Icons.menu_book_rounded,
                  compact: true,
                  onPressed: () => context.push('/explore'),
                ),
                TactileButton.subtle(
                  key: const ValueKey('wishlist-add-button'),
                  label: 'Add Wish',
                  icon: Icons.favorite_border_rounded,
                  compact: true,
                  onPressed: () => showSaveWishlistSheet(context),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: LeafiaSpacing.gutterMd),
        if (items.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(LeafiaSpacing.gutterLg),
            decoration: BoxDecoration(
              color: context.leafia.surfaceCard,
              borderRadius: LeafiaRadii.borderXl,
              border: Border.all(color: context.leafia.outlineSubtle),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: context.leafia.terracottaTint,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.favorite_outline_rounded,
                    color: context.leafia.terracottaDeep,
                    size: 22,
                  ),
                ),
                const SizedBox(width: LeafiaSpacing.gutterMd),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Dream plants go here',
                        style: LeafiaTypography.titleMd,
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Save species from the Encyclopedia with a target space and adopt them in one tap.',
                        style: LeafiaTypography.bodySm,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          )
        else
          Column(
            children: [
              for (var i = 0; i < items.length; i++) ...[
                _WishlistCard(
                  key: ValueKey('wishlist-card-${items[i].item.id}'),
                  row: items[i],
                  onEdit: () => showSaveWishlistSheet(
                    context,
                    existingItem: items[i].item,
                  ),
                  onDelete: () => _confirmDelete(context, ref, items[i]),
                  onAdopt: () => _adoptWishlistItem(context, ref, items[i]),
                  onOpenEncyclopedia: items[i].item.speciesKey != null
                      ? () =>
                            context.push('/explore/${items[i].item.speciesKey}')
                      : null,
                ),
                if (i < items.length - 1)
                  const SizedBox(height: LeafiaSpacing.gutterMd),
              ],
            ],
          ),
      ],
    );
  }
}

class _WishlistCard extends StatelessWidget {
  const _WishlistCard({
    super.key,
    required this.row,
    required this.onEdit,
    required this.onDelete,
    required this.onAdopt,
    this.onOpenEncyclopedia,
  });

  final WishlistItemWithSpace row;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onAdopt;
  final VoidCallback? onOpenEncyclopedia;

  @override
  Widget build(BuildContext context) {
    final item = row.item;
    final space = row.targetSpace;
    final priority = WishlistPriority.fromValue(item.priority);
    final entry = PlantEncyclopedia.findMatch(
      speciesKey: item.speciesKey,
      speciesName: item.speciesName,
      commonName: item.commonName,
    );
    final fitsTargetSpace =
        entry != null && space != null && entry.fitsSpace(space);

    final (prioBg, prioFg) = switch (priority) {
      WishlistPriority.high => (
        context.leafia.terracottaTint,
        context.leafia.onTerracottaTint,
      ),
      WishlistPriority.medium => (
        context.leafia.sageTint,
        context.leafia.onSageTint,
      ),
      WishlistPriority.low => (
        context.leafia.surfaceSubtle,
        context.leafia.onSurfaceSubtle,
      ),
    };

    return Container(
      padding: const EdgeInsets.all(LeafiaSpacing.gutterLg),
      decoration: BoxDecoration(
        color: context.leafia.surfaceCard,
        borderRadius: LeafiaRadii.borderXl,
        boxShadow: context.leafia.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: context.leafia.sageTint,
                  borderRadius: LeafiaRadii.borderMd,
                  border: Border.all(color: context.leafia.outlineSubtle),
                ),
                child: ClipRRect(
                  borderRadius: LeafiaRadii.borderMd,
                  child: PlantPhotoBox(
                    photoPath: item.photoPath,
                    fallbackAssetPath: entry?.referencePhotoAsset,
                    cacheWidth: 156,
                    fallbackIconSize: 22,
                  ),
                ),
              ),
              const SizedBox(width: LeafiaSpacing.gutterMd),
              Expanded(
                child: InkWell(
                  onTap: onOpenEncyclopedia,
                  borderRadius: LeafiaRadii.borderSm,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.commonName, style: LeafiaTypography.titleMd),
                      Text(item.speciesName, style: LeafiaTypography.bodySm),
                    ],
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Edit ${item.commonName}',
                onPressed: onEdit,
                icon: Icon(
                  Icons.edit_outlined,
                  size: 20,
                  color: context.leafia.forestGreen,
                ),
              ),
              IconButton(
                tooltip: 'Delete ${item.commonName}',
                onPressed: onDelete,
                icon: Icon(
                  Icons.delete_outline_rounded,
                  size: 20,
                  color: context.leafia.terracottaDeep,
                ),
              ),
            ],
          ),
          const SizedBox(height: LeafiaSpacing.gutterSm),
          Wrap(
            spacing: LeafiaSpacing.gutterSm,
            runSpacing: LeafiaSpacing.gutterXs,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: LeafiaSpacing.gutterSm,
                  vertical: LeafiaSpacing.gutterXs,
                ),
                decoration: BoxDecoration(
                  color: prioBg,
                  borderRadius: LeafiaRadii.borderFull,
                ),
                child: Text(
                  priority.displayName,
                  style: LeafiaTypography.labelSm.copyWith(color: prioFg),
                ),
              ),
              if (space != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: LeafiaSpacing.gutterSm,
                    vertical: LeafiaSpacing.gutterXs,
                  ),
                  decoration: BoxDecoration(
                    color: fitsTargetSpace
                        ? context.leafia.sageTint
                        : context.leafia.surfaceSubtle,
                    borderRadius: LeafiaRadii.borderFull,
                  ),
                  child: Text(
                    fitsTargetSpace
                        ? '${space.name} • Ideal light'
                        : 'Target: ${space.name}',
                    style: LeafiaTypography.labelSm.copyWith(
                      color: fitsTargetSpace
                          ? context.leafia.onSageTint
                          : context.leafia.onSurfaceSubtle,
                    ),
                  ),
                ),
              if (entry != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: LeafiaSpacing.gutterSm,
                    vertical: LeafiaSpacing.gutterXs,
                  ),
                  decoration: BoxDecoration(
                    color: entry.petSafe
                        ? context.leafia.sageTint
                        : context.leafia.terracottaTint,
                    borderRadius: LeafiaRadii.borderFull,
                  ),
                  child: Text(
                    entry.petSafe ? 'Pet-Safe' : 'Caution: Pets',
                    style: LeafiaTypography.labelSm.copyWith(
                      color: entry.petSafe
                          ? context.leafia.onSageTint
                          : context.leafia.onTerracottaTint,
                    ),
                  ),
                ),
            ],
          ),
          if (item.notes != null && item.notes!.trim().isNotEmpty) ...[
            const SizedBox(height: LeafiaSpacing.gutterSm),
            Text(item.notes!.trim(), style: LeafiaTypography.bodySm),
          ],
          const SizedBox(height: LeafiaSpacing.gutterMd),
          TactileButton(
            key: ValueKey('adopt-wishlist-${item.id}'),
            label: 'Adopted! Move to My Plants',
            icon: Icons.local_florist_rounded,
            backgroundColor: context.leafia.forestGreen,
            foregroundColor: context.leafia.onForestGreen,
            lipColor: context.leafia.forestGreenLip,
            expand: true,
            compact: true,
            onPressed: onAdopt,
          ),
        ],
      ),
    );
  }
}
