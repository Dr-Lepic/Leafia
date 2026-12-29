import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/core/widgets/tactile_button.dart';
import 'package:leafia/data/providers/database_providers.dart';
import 'package:leafia/data/seed/plant_encyclopedia.dart';
import 'package:leafia/features/explore/widgets/save_wishlist_sheet.dart';
import 'package:leafia/features/explore/widgets/toxicity_breakdown_card.dart';
import 'package:leafia/features/plant_passport/widgets/plant_photo_box.dart';
import 'package:leafia/features/plants/widgets/add_edit_plant_sheet.dart';
import 'package:material_ui/material_ui.dart';

/// Full FloraLens-style botanical species detail route (`/explore/:speciesKey`).
class SpeciesDetailScreen extends ConsumerWidget {
  const SpeciesDetailScreen({super.key, required this.speciesKey});

  final String speciesKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entry = PlantEncyclopedia.byKey(speciesKey);
    if (entry == null) {
      return Scaffold(
        backgroundColor: context.leafia.canvas,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(LeafiaSpacing.pageMargin),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconButton(
                  tooltip: 'Back',
                  onPressed: () =>
                      context.canPop() ? context.pop() : context.go('/explore'),
                  icon: Icon(
                    Icons.arrow_back_rounded,
                    color: context.leafia.forestGreen,
                  ),
                ),
                const SizedBox(height: LeafiaSpacing.gutterLg),
                const Text(
                  'Species not found',
                  style: LeafiaTypography.headlineMd,
                ),
                const SizedBox(height: LeafiaSpacing.gutterSm),
                const Text(
                  'Return to the Plant Encyclopedia to browse all available species.',
                  style: LeafiaTypography.bodyMd,
                ),
              ],
            ),
          ),
        ),
      );
    }

    final spaces = ref.watch(spacesStreamProvider).asData?.value ?? const [];
    final wishlistKeys =
        ref.watch(wishlistSpeciesKeysStreamProvider).asData?.value ??
        const <String>{};
    final isSaved = wishlistKeys.contains(entry.speciesKey);
    final fittingSpaces = spaces.where(entry.fitsSpace).toList();

    return Scaffold(
      backgroundColor: context.leafia.canvas,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: context.leafia.surfaceCard,
          border: Border(top: BorderSide(color: context.leafia.outlineSubtle)),
          boxShadow: context.leafia.navBarShadow,
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              LeafiaSpacing.pageMargin,
              LeafiaSpacing.gutterMd,
              LeafiaSpacing.pageMargin,
              LeafiaSpacing.gutterMd,
            ),
            child: Row(
              children: [
                Expanded(
                  child: TactileButton.subtle(
                    key: const ValueKey('species-save-wishlist-button'),
                    label: isSaved ? 'In Wishlist' : 'Save to Wishlist',
                    icon: isSaved
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    expand: true,
                    onPressed: () async {
                      HapticFeedback.selectionClick();
                      if (isSaved) {
                        await ref
                            .read(wishlistDaoProvider)
                            .deleteBySpeciesKey(entry.speciesKey);
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(
                            SnackBar(
                              content: Text(
                                'Removed ${entry.commonName} from Wishlist',
                              ),
                            ),
                          );
                      } else {
                        final savedId = await showSaveWishlistSheet(
                          context,
                          encyclopediaEntry: entry,
                        );
                        if (savedId != null && context.mounted) {
                          ScaffoldMessenger.of(context)
                            ..hideCurrentSnackBar()
                            ..showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Saved ${entry.commonName} to Wishlist',
                                ),
                              ),
                            );
                        }
                      }
                    },
                  ),
                ),
                const SizedBox(width: LeafiaSpacing.gutterSm),
                Expanded(
                  child: TactileButton(
                    key: const ValueKey('species-add-to-plants-button'),
                    label: 'Add to My Plants',
                    icon: Icons.add_rounded,
                    backgroundColor: context.leafia.forestGreen,
                    foregroundColor: context.leafia.onForestGreen,
                    lipColor: context.leafia.forestGreenLip,
                    expand: true,
                    onPressed: () async {
                      final createdId = await showAddEditPlantSheet(
                        context,
                        initialEncyclopediaEntry: entry,
                        initialSpaceId: fittingSpaces.isNotEmpty
                            ? fittingSpaces.first.id
                            : null,
                      );
                      if (createdId != null && context.mounted) {
                        ScaffoldMessenger.of(context)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(
                            SnackBar(
                              content: Text(
                                'Added ${entry.commonName} to My Plants',
                              ),
                            ),
                          );
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                LeafiaSpacing.pageMargin,
                LeafiaSpacing.gutterSm,
                LeafiaSpacing.pageMargin,
                LeafiaSpacing.section,
              ),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Top bar
                    Row(
                      children: [
                        IconButton(
                          tooltip: 'Back',
                          onPressed: () => context.canPop()
                              ? context.pop()
                              : context.go('/explore'),
                          icon: Icon(
                            Icons.arrow_back_rounded,
                            color: context.leafia.forestGreen,
                          ),
                        ),
                        const Spacer(),
                        TactileButton.subtle(
                          key: const ValueKey('species-compare-button'),
                          label: 'Compare',
                          icon: Icons.compare_arrows_rounded,
                          compact: true,
                          onPressed: () {
                            context.push(
                              '/explore/compare?a=${entry.speciesKey}',
                            );
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: LeafiaSpacing.gutterSm),

                    // Botanical Header Card with bundled species reference photo
                    Container(
                      width: double.infinity,
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: context.leafia.surfaceCard,
                        borderRadius: LeafiaRadii.borderXl,
                        border: context.leafia.isDark
                            ? Border.all(color: context.leafia.sageBorder)
                            : null,
                        boxShadow: context.leafia.cardShadow,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            height: 204,
                            width: double.infinity,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                SpeciesReferencePhoto(
                                  key: const ValueKey('species-detail-photo'),
                                  assetPath: entry.referencePhotoAsset,
                                  fallbackIconSize: 56,
                                ),
                                IgnorePointer(
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          Colors.transparent,
                                          context.leafia.photoScrim.withValues(
                                            alpha: 0.36,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                PositionedDirectional(
                                  start: LeafiaSpacing.gutterLg,
                                  bottom: LeafiaSpacing.gutterMd,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: LeafiaSpacing.gutterSm + 2,
                                      vertical: LeafiaSpacing.gutterXs,
                                    ),
                                    decoration: BoxDecoration(
                                      color: context.leafia.photoScrim
                                          .withValues(alpha: 0.62),
                                      borderRadius: LeafiaRadii.borderFull,
                                    ),
                                    child: Text(
                                      'Reference photo',
                                      style: LeafiaTypography.labelSm.copyWith(
                                        color: LeafiaColors.onForestGreen,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(
                              LeafiaSpacing.gutterXl,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  entry.commonName,
                                  style: LeafiaTypography.headlineLgMobile,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  entry.speciesName,
                                  style: LeafiaTypography.speciesItalic
                                      .copyWith(
                                        color: context.leafia.textMuted,
                                      ),
                                ),
                                const SizedBox(height: LeafiaSpacing.gutterMd),
                                Wrap(
                                  spacing: LeafiaSpacing.gutterSm,
                                  runSpacing: LeafiaSpacing.gutterSm,
                                  children: [
                                    _TaxonomyPill(
                                      label: 'Family: ${entry.family}',
                                    ),
                                    _TaxonomyPill(
                                      label: 'Genus: ${entry.genus}',
                                    ),
                                    _TaxonomyPill(
                                      label: 'Origin: ${entry.origin}',
                                    ),
                                    _TaxonomyPill(
                                      label:
                                          'Care: ${entry.difficulty.displayName}',
                                    ),
                                    _TaxonomyPill(
                                      label:
                                          'Growth: ${entry.growthRate.displayName}',
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: LeafiaSpacing.gutterLg),

                    // Care Conditions Grid (2x3)
                    const Text(
                      'Ideal Care Profile',
                      style: LeafiaTypography.headlineMd,
                    ),
                    const SizedBox(height: LeafiaSpacing.gutterMd),
                    GridView(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: LeafiaSpacing.gutterMd,
                        mainAxisSpacing: LeafiaSpacing.gutterMd,
                        mainAxisExtent:
                            54.0 +
                            56.0 *
                                (MediaQuery.textScalerOf(context).scale(14) /
                                        14)
                                    .clamp(1.0, 2.5),
                      ),
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      children: [
                        _CareMetricTile(
                          icon: Icons.wb_sunny_outlined,
                          iconBg: context.leafia.sageTint,
                          iconFg: context.leafia.forestGreen,
                          label: 'Light & Lux',
                          value: entry.recommendedLight.displayName,
                          subvalue: entry.luxRange.format(
                            ' lux',
                            commaFormat: true,
                          ),
                        ),
                        _CareMetricTile(
                          icon: Icons.water_drop_outlined,
                          iconBg: context.leafia.waterTint,
                          iconFg: context.leafia.onWaterTint,
                          label: 'Watering',
                          value: 'Every ${entry.defaultWateringDays} days',
                          subvalue: entry.defaultWateringMethod.displayName,
                        ),
                        _CareMetricTile(
                          icon: Icons.thermostat_rounded,
                          iconBg: context.leafia.terracottaTint,
                          iconFg: context.leafia.onTerracottaTint,
                          label: 'Temperature',
                          value: entry.tempRangeC.format('°C'),
                          subvalue: 'Ideal indoor band',
                        ),
                        _CareMetricTile(
                          icon: Icons.water_outlined,
                          iconBg: context.leafia.waterTint,
                          iconFg: context.leafia.onWaterTint,
                          label: 'Humidity',
                          value: entry.humidityRangePercent.format('%'),
                          subvalue: entry.mistingSensitive
                              ? 'Keep foliage dry'
                              : 'Appreciates humidity',
                        ),
                        _CareMetricTile(
                          icon: Icons.science_outlined,
                          iconBg: context.leafia.sageTint,
                          iconFg: context.leafia.forestGreen,
                          label: 'Soil pH',
                          value: entry.soilPhRange.format(' pH'),
                          subvalue: entry.recommendedSoilMixType,
                        ),
                        _CareMetricTile(
                          icon: Icons.yard_outlined,
                          iconBg: context.leafia.terracottaTint,
                          iconFg: context.leafia.onTerracottaTint,
                          label: 'Starter Pot',
                          value:
                              '${entry.defaultPotMaterial.displayName} ${entry.defaultPotSizeInches.toStringAsFixed(0)} in',
                          subvalue: 'With drainage hole',
                        ),
                      ],
                    ),

                    const SizedBox(height: LeafiaSpacing.section),

                    // Granular Toxicity Checker Breakdown
                    ToxicityBreakdownCard(
                      key: const ValueKey('species-toxicity-card'),
                      profile: entry.toxicity,
                      title: 'Toxicity Checker',
                      subtitle: 'Cats, dogs & humans safety breakdown',
                      showFullDetails: true,
                    ),

                    const SizedBox(height: LeafiaSpacing.section),

                    // Soil, Propagation & Grower Tip
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(LeafiaSpacing.gutterLg),
                      decoration: BoxDecoration(
                        color: context.leafia.surfaceCard,
                        borderRadius: LeafiaRadii.borderXl,
                        boxShadow: context.leafia.cardShadow,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Soil, Propagation & Tips',
                            style: LeafiaTypography.titleMd,
                          ),
                          const SizedBox(height: LeafiaSpacing.gutterMd),
                          Text(
                            'Recommended Soil Mix',
                            style: LeafiaTypography.labelSm,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            entry.recommendedSoilMixType,
                            style: LeafiaTypography.bodyMd,
                          ),
                          const SizedBox(height: LeafiaSpacing.gutterMd),
                          Text(
                            'Propagation Methods',
                            style: LeafiaTypography.labelSm,
                          ),
                          const SizedBox(height: LeafiaSpacing.gutterXs),
                          Wrap(
                            spacing: LeafiaSpacing.gutterSm,
                            runSpacing: LeafiaSpacing.gutterXs,
                            children: [
                              for (final method in entry.propagationMethods)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: LeafiaSpacing.gutterSm,
                                    vertical: LeafiaSpacing.gutterXs,
                                  ),
                                  decoration: BoxDecoration(
                                    color: context.leafia.sageTint,
                                    borderRadius: LeafiaRadii.borderFull,
                                  ),
                                  child: Text(
                                    method,
                                    style: LeafiaTypography.labelSm.copyWith(
                                      color: context.leafia.onSageTint,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: LeafiaSpacing.gutterMd),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(
                              LeafiaSpacing.gutterMd,
                            ),
                            decoration: BoxDecoration(
                              color: context.leafia.surfaceSubtle,
                              borderRadius: LeafiaRadii.borderBase,
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.tips_and_updates_outlined,
                                  size: 18,
                                  color: context.leafia.forestGreen,
                                ),
                                const SizedBox(width: LeafiaSpacing.gutterSm),
                                Expanded(
                                  child: Text(
                                    entry.careTip,
                                    style: LeafiaTypography.bodyMd,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    if (fittingSpaces.isNotEmpty) ...[
                      const SizedBox(height: LeafiaSpacing.section),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(LeafiaSpacing.gutterLg),
                        decoration: BoxDecoration(
                          color: context.leafia.sageTint,
                          borderRadius: LeafiaRadii.borderXl,
                          border: Border.all(color: context.leafia.sageBorder),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.check_circle_rounded,
                                  size: 18,
                                  color: context.leafia.forestGreen,
                                ),
                                const SizedBox(width: LeafiaSpacing.gutterSm),
                                Text(
                                  'Great fit for your spaces',
                                  style: LeafiaTypography.titleMd.copyWith(
                                    color: context.leafia.onSageTint,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: LeafiaSpacing.gutterSm),
                            Wrap(
                              spacing: LeafiaSpacing.gutterSm,
                              runSpacing: LeafiaSpacing.gutterXs,
                              children: [
                                for (final space in fittingSpaces)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: LeafiaSpacing.gutterMd,
                                      vertical: LeafiaSpacing.gutterXs,
                                    ),
                                    decoration: BoxDecoration(
                                      color: context.leafia.surfaceCard,
                                      borderRadius: LeafiaRadii.borderFull,
                                    ),
                                    child: Text(
                                      '${space.name} • ${space.lightLevel.displayName}',
                                      style: LeafiaTypography.labelSm.copyWith(
                                        color: context.leafia.forestGreen,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TaxonomyPill extends StatelessWidget {
  const _TaxonomyPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: LeafiaSpacing.gutterSm,
        vertical: LeafiaSpacing.gutterXs,
      ),
      decoration: BoxDecoration(
        color: context.leafia.surfaceSubtle,
        borderRadius: LeafiaRadii.borderFull,
      ),
      child: Text(
        label,
        style: LeafiaTypography.labelSm.copyWith(
          color: context.leafia.onSurfaceSubtle,
        ),
      ),
    );
  }
}

class _CareMetricTile extends StatelessWidget {
  const _CareMetricTile({
    required this.icon,
    required this.iconBg,
    required this.iconFg,
    required this.label,
    required this.value,
    required this.subvalue,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconFg;
  final String label;
  final String value;
  final String subvalue;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(LeafiaSpacing.gutterMd),
      decoration: BoxDecoration(
        color: context.leafia.surfaceCard,
        borderRadius: LeafiaRadii.borderLg,
        boxShadow: context.leafia.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
                child: Icon(icon, size: 15, color: iconFg),
              ),
              const SizedBox(width: LeafiaSpacing.gutterSm),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: LeafiaTypography.labelSm,
                ),
              ),
            ],
          ),
          const SizedBox(height: LeafiaSpacing.gutterSm),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: LeafiaTypography.tabular(LeafiaTypography.labelLg),
          ),
          Text(
            subvalue,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: LeafiaTypography.tabular(LeafiaTypography.bodySm),
          ),
        ],
      ),
    );
  }
}
