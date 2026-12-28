import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/core/widgets/botanical_empty_medallion.dart';
import 'package:leafia/core/widgets/leafia_circle_icon_button.dart';
import 'package:leafia/core/widgets/tactile_button.dart';
import 'package:leafia/data/db/daos/plants_dao.dart';
import 'package:leafia/data/db/daos/spaces_dao.dart';
import 'package:leafia/data/providers/database_providers.dart';
import 'package:leafia/data/seed/demo_seed.dart';
import 'package:leafia/features/plant_passport/plant_passport_screen.dart';
import 'package:leafia/features/plants/widgets/add_edit_plant_sheet.dart';
import 'package:leafia/features/plants/widgets/microclimate_space_strip.dart';
import 'package:leafia/features/plants/widgets/plant_grid_card.dart';
import 'package:leafia/features/plants/widgets/spaces_manager_sheet.dart';
import 'package:leafia/features/plants/widgets/wishlist_section.dart';
import 'package:material_ui/material_ui.dart';

class MyPlantsScreen extends ConsumerStatefulWidget {
  const MyPlantsScreen({super.key});

  @override
  ConsumerState<MyPlantsScreen> createState() => _MyPlantsScreenState();
}

class _MyPlantsScreenState extends ConsumerState<MyPlantsScreen> {
  final _searchController = TextEditingController();
  final _searchFocusNode = FocusNode();
  bool _isSearchExpanded = false;
  int? _selectedPlantId;

  @override
  void initState() {
    super.initState();
    final initialQuery = ref.read(myPlantsSearchQueryProvider);
    if (initialQuery.isNotEmpty) {
      _searchController.text = initialQuery;
      _isSearchExpanded = true;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _toggleSearch() {
    HapticFeedback.selectionClick();
    setState(() {
      _isSearchExpanded = !_isSearchExpanded;
    });
    if (_isSearchExpanded) {
      _searchFocusNode.requestFocus();
    } else {
      _searchFocusNode.unfocus();
      _searchController.clear();
      ref.read(myPlantsSearchQueryProvider.notifier).clear();
    }
  }

  void _clearAllFilters() {
    _searchController.clear();
    ref.read(myPlantsSearchQueryProvider.notifier).clear();
    ref.read(myPlantsSpaceFilterProvider.notifier).clear();
  }

  List<PlantSummary> _applyFilters({
    required List<PlantSummary> summaries,
    required int? selectedSpaceId,
    required String searchQuery,
  }) {
    final normalized = searchQuery.trim().toLowerCase();
    return summaries.where((summary) {
      if (selectedSpaceId != null && summary.space.id != selectedSpaceId) {
        return false;
      }
      if (normalized.isEmpty) return true;
      final nickname = summary.plant.nickname.toLowerCase();
      final species = summary.plant.speciesName.toLowerCase();
      final spaceName = summary.space.name.toLowerCase();
      final mixName = (summary.soilMix?.name ?? '').toLowerCase();
      return nickname.contains(normalized) ||
          species.contains(normalized) ||
          spaceName.contains(normalized) ||
          mixName.contains(normalized);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.leafia;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final summariesAsync = ref.watch(plantSummariesStreamProvider);
    final spacesAsync = ref.watch(spacesWithCountsStreamProvider);
    final selectedSpaceId = ref.watch(myPlantsSpaceFilterProvider);
    final searchQuery = ref.watch(myPlantsSearchQueryProvider);
    final now = ref.watch(todayClockProvider)();

    final allSummaries =
        summariesAsync.asData?.value ?? const <PlantSummary>[];
    final spaces = spacesAsync.asData?.value ?? const <SpaceWithPlantCount>[];

    final filteredSummaries = _applyFilters(
      summaries: allSummaries,
      selectedSpaceId: selectedSpaceId,
      searchQuery: searchQuery,
    );

    return SafeArea(
      bottom: false,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isTwoPane =
              constraints.maxWidth >= 880 && allSummaries.isNotEmpty;
          final int? activeDetailPlantId;
          if (isTwoPane) {
            final matchingSelected =
                _selectedPlantId != null &&
                filteredSummaries.any((s) => s.plant.id == _selectedPlantId);
            if (matchingSelected) {
              activeDetailPlantId = _selectedPlantId;
            } else if (filteredSummaries.isNotEmpty) {
              activeDetailPlantId = filteredSummaries.first.plant.id;
            } else {
              activeDetailPlantId = allSummaries.first.plant.id;
            }
          } else {
            activeDetailPlantId = null;
          }

          final gridColumns = isTwoPane
              ? 2
              : switch (constraints.maxWidth) {
                  >= 600 => 3,
                  _ => 2,
                };

          final masterList = CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  LeafiaSpacing.pageMargin,
                  LeafiaSpacing.gutterLg,
                  LeafiaSpacing.pageMargin,
                  LeafiaSpacing.gutterMd,
                ),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _MyPlantsHeader(
                        totalCount: allSummaries.length,
                        isSearchActive: _isSearchExpanded,
                        onToggleSearch: _toggleSearch,
                        onOpenTools: () => context.push('/tools'),
                        onAddPlant: () => showAddEditPlantSheet(context),
                      ),
                      AnimatedSize(
                        duration: disableAnimations
                            ? Duration.zero
                            : LeafiaMotion.accordionToggleDuration,
                        curve: LeafiaMotion.accordionToggleCurve,
                        alignment: Alignment.topCenter,
                        child: _isSearchExpanded
                            ? Padding(
                                padding: const EdgeInsets.only(
                                  top: LeafiaSpacing.gutterMd,
                                ),
                                child: TextField(
                                  key: const ValueKey('my-plants-search-field'),
                                  controller: _searchController,
                                  focusNode: _searchFocusNode,
                                  onChanged: (value) {
                                    ref
                                        .read(
                                          myPlantsSearchQueryProvider.notifier,
                                        )
                                        .setQuery(value);
                                  },
                                  decoration: InputDecoration(
                                    hintText:
                                        'Search by name, species, space, or soil mix...',
                                    prefixIcon: Icon(
                                      Icons.search_rounded,
                                      color: palette.forestGreen,
                                    ),
                                    suffixIcon: searchQuery.isNotEmpty
                                        ? IconButton(
                                            tooltip: 'Clear search',
                                            onPressed: () {
                                              _searchController.clear();
                                              ref
                                                  .read(
                                                    myPlantsSearchQueryProvider
                                                        .notifier,
                                                  )
                                                  .clear();
                                            },
                                            icon: const Icon(
                                              Icons.close_rounded,
                                              size: 20,
                                            ),
                                          )
                                        : null,
                                  ),
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                      if (spaces.isNotEmpty) ...[
                        const SizedBox(height: LeafiaSpacing.gutterMd),
                        MicroclimateSpaceStrip(
                          spaces: spaces,
                          selectedSpaceId: selectedSpaceId,
                          onToggleSpace: (spaceId) {
                            ref
                                .read(myPlantsSpaceFilterProvider.notifier)
                                .toggleSpace(spaceId);
                          },
                          onManageSpaces: () => showSpacesManagerSheet(context),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              if (summariesAsync.isLoading && !summariesAsync.hasValue)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: CircularProgressIndicator(
                      color: palette.forestGreen,
                    ),
                  ),
                )
              else if (allSummaries.isEmpty)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    LeafiaSpacing.pageMargin,
                    LeafiaSpacing.gutterSm,
                    LeafiaSpacing.pageMargin,
                    LeafiaSpacing.section,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: _EmptyCollectionCard(
                      onAddPlant: () => showAddEditPlantSheet(context),
                      onLoadSample: () async {
                        final db = ref.read(appDatabaseProvider);
                        await DemoSeed.seedSampleData(db, now: now);
                      },
                    ),
                  ),
                )
              else if (filteredSummaries.isEmpty)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    LeafiaSpacing.pageMargin,
                    LeafiaSpacing.gutterSm,
                    LeafiaSpacing.pageMargin,
                    LeafiaSpacing.section,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: _NoMatchingPlantsCard(
                      onClearFilters: _clearAllFilters,
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    LeafiaSpacing.pageMargin,
                    0,
                    LeafiaSpacing.pageMargin,
                    LeafiaSpacing.section,
                  ),
                  sliver: SliverGrid(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: gridColumns,
                      crossAxisSpacing: LeafiaSpacing.gutterMd,
                      mainAxisSpacing: LeafiaSpacing.gutterMd,
                      mainAxisExtent:
                          186.0 +
                          76.0 *
                              (MediaQuery.textScalerOf(context).scale(14) / 14)
                                  .clamp(1.0, 2.5),
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final summary = filteredSummaries[index];
                        final isSelected =
                            isTwoPane && summary.plant.id == activeDetailPlantId;
                        return PlantGridCard(
                          key: ValueKey('plant-card-${summary.plant.id}'),
                          summary: summary,
                          isSelected: isSelected,
                          onTap: () {
                            if (isTwoPane) {
                              HapticFeedback.selectionClick();
                              setState(
                                () => _selectedPlantId = summary.plant.id,
                              );
                            } else {
                              context.push('/plants/${summary.plant.id}');
                            }
                          },
                        );
                      },
                      childCount: filteredSummaries.length,
                    ),
                  ),
                ),
              const SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  LeafiaSpacing.pageMargin,
                  0,
                  LeafiaSpacing.pageMargin,
                  LeafiaSpacing.section,
                ),
                sliver: SliverToBoxAdapter(
                  child: WishlistSection(),
                ),
              ),
            ],
          );

          if (!isTwoPane || activeDetailPlantId == null) {
            return masterList;
          }

          return Row(
            key: const ValueKey('my-plants-master-detail-layout'),
            children: [
              Expanded(flex: 5, child: masterList),
              VerticalDivider(
                width: 1,
                thickness: 1,
                color: palette.outlineSubtle,
              ),
              Expanded(
                flex: 6,
                child: PlantPassportScreen(
                  key: ValueKey('master-detail-passport-$activeDetailPlantId'),
                  plantId: activeDetailPlantId,
                  embedded: true,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _MyPlantsHeader extends StatelessWidget {
  const _MyPlantsHeader({
    required this.totalCount,
    required this.isSearchActive,
    required this.onToggleSearch,
    required this.onOpenTools,
    required this.onAddPlant,
  });

  final int totalCount;
  final bool isSearchActive;
  final VoidCallback onToggleSearch;
  final VoidCallback onOpenTools;
  final VoidCallback onAddPlant;

  @override
  Widget build(BuildContext context) {
    final palette = context.leafia;
    final titleGroup = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Text(
            'My Plants',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: LeafiaTypography.headlineLgMobile.copyWith(
              color: palette.onCanvas,
            ),
          ),
        ),
        const SizedBox(width: LeafiaSpacing.gutterSm),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: LeafiaSpacing.gutterSm,
            vertical: LeafiaSpacing.gutterXs,
          ),
          decoration: BoxDecoration(
            color: palette.sageTint,
            borderRadius: LeafiaRadii.borderFull,
          ),
          child: Text(
            '$totalCount Potted',
            style: LeafiaTypography.tabular(
              LeafiaTypography.labelSm,
            ).copyWith(color: palette.onSageTint),
          ),
        ),
      ],
    );

    final actionsGroup = Wrap(
      spacing: LeafiaSpacing.gutterXs,
      runSpacing: LeafiaSpacing.gutterXs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        LeafiaCircleIconButton(
          label: 'Search plants',
          tooltip: isSearchActive ? 'Close search' : 'Search plants',
          icon: isSearchActive ? Icons.close_rounded : Icons.search_rounded,
          isActive: isSearchActive,
          onTap: onToggleSearch,
        ),
        TactileButton(
          key: const ValueKey('my-plants-tools-button'),
          label: 'Tools',
          icon: Icons.auto_fix_high_rounded,
          compact: true,
          backgroundColor: palette.sageTint,
          foregroundColor: palette.onSageTint,
          borderColor: palette.sageBorder,
          onPressed: onOpenTools,
        ),
        TactileButton(
          label: 'Add Plant',
          icon: Icons.add_rounded,
          compact: true,
          backgroundColor: palette.forestGreen,
          foregroundColor: palette.onForestGreen,
          lipColor: palette.forestGreenLip,
          onPressed: onAddPlant,
        ),
      ],
    );

    return SizedBox(
      width: double.infinity,
      child: Wrap(
        spacing: LeafiaSpacing.gutterSm,
        runSpacing: LeafiaSpacing.gutterSm,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [titleGroup, actionsGroup],
      ),
    );
  }
}

class _EmptyCollectionCard extends StatelessWidget {
  const _EmptyCollectionCard({
    required this.onAddPlant,
    required this.onLoadSample,
  });

  final VoidCallback onAddPlant;
  final VoidCallback onLoadSample;

  @override
  Widget build(BuildContext context) {
    final palette = context.leafia;
    return Container(
      padding: const EdgeInsets.all(LeafiaSpacing.gutterXl),
      decoration: BoxDecoration(
        color: palette.surfaceCard,
        borderRadius: LeafiaRadii.borderXl,
        border: palette.cardBorder,
        boxShadow: palette.cardShadow,
      ),
      child: Column(
        children: [
          const BotanicalEmptyMedallion(
            icon: Icons.local_florist_rounded,
            motif: BotanicalMedallionMotif.pottedJungle,
            size: 68,
          ),
          const SizedBox(height: LeafiaSpacing.gutterMd),
          Text(
            'Your indoor jungle starts here',
            style: LeafiaTypography.headlineMd.copyWith(
              color: palette.onSurfaceCard,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: LeafiaSpacing.gutterXs),
          ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: LeafiaSpacing.maxEmptyProseWidth,
            ),
            child: Text(
              'Add your first potted houseplant from our offline Plant Encyclopedia, or load a sample veranda collection to explore.',
              style: LeafiaTypography.bodyMd.copyWith(color: palette.textMuted),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: LeafiaSpacing.gutterLg),
          TactileButton(
            label: 'Add Plant',
            icon: Icons.add_rounded,
            backgroundColor: palette.forestGreen,
            foregroundColor: palette.onForestGreen,
            lipColor: palette.forestGreenLip,
            expand: true,
            onPressed: onAddPlant,
          ),
          const SizedBox(height: LeafiaSpacing.gutterSm),
          TactileButton.subtle(
            label: 'Load Sample Garden',
            icon: Icons.auto_awesome_rounded,
            expand: true,
            onPressed: onLoadSample,
          ),
        ],
      ),
    );
  }
}

class _NoMatchingPlantsCard extends StatelessWidget {
  const _NoMatchingPlantsCard({required this.onClearFilters});

  final VoidCallback onClearFilters;

  @override
  Widget build(BuildContext context) {
    final palette = context.leafia;
    return Container(
      padding: const EdgeInsets.all(LeafiaSpacing.gutterXl),
      decoration: BoxDecoration(
        color: palette.surfaceCard,
        borderRadius: LeafiaRadii.borderXl,
        border: palette.cardBorder,
        boxShadow: palette.cardShadow,
      ),
      child: Column(
        children: [
          Icon(
            Icons.search_off_rounded,
            size: 36,
            color: palette.textMuted,
          ),
          const SizedBox(height: LeafiaSpacing.gutterSm),
          Text(
            'No matching potted plants',
            style: LeafiaTypography.titleMd.copyWith(
              color: palette.onSurfaceCard,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: LeafiaSpacing.gutterXs),
          Text(
            'Try another search term or clear your space filter.',
            style: LeafiaTypography.bodySm.copyWith(color: palette.textMuted),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: LeafiaSpacing.gutterMd),
          TactileButton.subtle(
            label: 'Clear Filters',
            compact: true,
            onPressed: onClearFilters,
          ),
        ],
      ),
    );
  }
}
