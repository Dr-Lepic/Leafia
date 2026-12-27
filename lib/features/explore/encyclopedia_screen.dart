import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/core/widgets/tactile_button.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:leafia/data/providers/database_providers.dart';
import 'package:leafia/data/seed/plant_encyclopedia.dart';
import 'package:leafia/features/explore/widgets/save_wishlist_sheet.dart';
import 'package:leafia/features/explore/widgets/toxicity_breakdown_card.dart';
import 'package:material_ui/material_ui.dart';

/// Offline Plant Encyclopedia Browser (`/explore`).
class EncyclopediaScreen extends ConsumerStatefulWidget {
  const EncyclopediaScreen({super.key});

  @override
  ConsumerState<EncyclopediaScreen> createState() => _EncyclopediaScreenState();
}

class _EncyclopediaScreenState extends ConsumerState<EncyclopediaScreen> {
  final _searchController = TextEditingController();

  String _query = '';
  LightLevel? _lightFilter;
  bool _petSafeOnly = false;
  PlantDifficulty? _difficultyFilter;
  bool _fitsMySpaceOnly = false;
  int? _selectedSpaceId;

  // Up to 2 species keys queued for quick side-by-side comparison.
  final List<String> _compareKeys = [];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool get _hasActiveFilters =>
      _query.trim().isNotEmpty ||
      _lightFilter != null ||
      _petSafeOnly ||
      _difficultyFilter != null ||
      _fitsMySpaceOnly;

  void _clearFilters() {
    _searchController.clear();
    setState(() {
      _query = '';
      _lightFilter = null;
      _petSafeOnly = false;
      _difficultyFilter = null;
      _fitsMySpaceOnly = false;
      _selectedSpaceId = null;
    });
  }

  void _toggleCompare(String speciesKey) {
    HapticFeedback.selectionClick();
    setState(() {
      if (_compareKeys.contains(speciesKey)) {
        _compareKeys.remove(speciesKey);
      } else {
        if (_compareKeys.length >= 2) {
          _compareKeys.removeAt(0);
        }
        _compareKeys.add(speciesKey);
      }
    });
  }

  void _openCompare() {
    final uri = Uri(
      path: '/explore/compare',
      queryParameters: {
        if (_compareKeys.isNotEmpty) 'a': _compareKeys[0],
        if (_compareKeys.length > 1) 'b': _compareKeys[1],
      },
    );
    context.push(uri.toString());
  }

  Future<void> _toggleWishlist(
    PlantEncyclopediaEntry entry,
    bool isSaved,
  ) async {
    HapticFeedback.selectionClick();
    final dao = ref.read(wishlistDaoProvider);
    if (isSaved) {
      await dao.deleteBySpeciesKey(entry.speciesKey);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Removed ${entry.commonName} from Wishlist')),
        );
    } else {
      final savedId = await showSaveWishlistSheet(
        context,
        encyclopediaEntry: entry,
      );
      if (savedId != null && mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(content: Text('Saved ${entry.commonName} to Wishlist')),
          );
      }
    }
  }

  void _navigateBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/plants');
    }
  }

  @override
  Widget build(BuildContext context) {
    final spaces = ref.watch(spacesStreamProvider).asData?.value ?? const [];
    final wishlistKeys =
        ref.watch(wishlistSpeciesKeysStreamProvider).asData?.value ??
        const <String>{};

    final activeFitSpaces = !_fitsMySpaceOnly
        ? null
        : _selectedSpaceId != null
        ? spaces.where((s) => s.id == _selectedSpaceId).toList()
        : spaces;

    final results = PlantEncyclopedia.filter(
      query: _query,
      lightLevel: _lightFilter,
      petSafeOnly: _petSafeOnly,
      difficulty: _difficultyFilter,
      fitsSpaces: activeFitSpaces,
    );

    return Scaffold(
      backgroundColor: LeafiaColors.creamCanvas,
      bottomNavigationBar: _compareKeys.isNotEmpty
          ? _CompareTrayBar(
              compareKeys: _compareKeys,
              onCompare: _openCompare,
              onClear: () => setState(_compareKeys.clear),
            )
          : null,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                LeafiaSpacing.pageMargin,
                LeafiaSpacing.gutterSm,
                LeafiaSpacing.pageMargin,
                LeafiaSpacing.gutterMd,
              ),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        IconButton(
                          tooltip: 'Back',
                          onPressed: _navigateBack,
                          icon: const Icon(
                            Icons.arrow_back_rounded,
                            color: LeafiaColors.forestGreen,
                          ),
                        ),
                        const SizedBox(width: LeafiaSpacing.gutterXs),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Plant Encyclopedia',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: LeafiaTypography.headlineLgMobile,
                              ),
                              Text(
                                '${PlantEncyclopedia.all.length} offline species • Care & toxicity',
                                style: LeafiaTypography.tabular(
                                  LeafiaTypography.bodySm,
                                ),
                              ),
                            ],
                          ),
                        ),
                        TactileButton.subtle(
                          key: const ValueKey('encyclopedia-compare-button'),
                          label: 'Compare',
                          icon: Icons.compare_arrows_rounded,
                          compact: true,
                          onPressed: _openCompare,
                        ),
                      ],
                    ),
                    const SizedBox(height: LeafiaSpacing.gutterMd),
                    TextField(
                      key: const ValueKey('encyclopedia-search-field'),
                      controller: _searchController,
                      onChanged: (value) => setState(() => _query = value),
                      decoration: InputDecoration(
                        hintText:
                            'Search species, family, origin, or soil mix...',
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          color: LeafiaColors.forestGreen,
                        ),
                        suffixIcon: _query.isNotEmpty
                            ? IconButton(
                                tooltip: 'Clear search',
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _query = '');
                                },
                                icon: const Icon(Icons.close_rounded, size: 20),
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(height: LeafiaSpacing.gutterMd),
                    // Primary quick filter pills
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          FilterChip(
                            key: const ValueKey('filter-pet-safe'),
                            avatar: Icon(
                              Icons.pets_rounded,
                              size: 16,
                              color: _petSafeOnly
                                  ? LeafiaColors.onSageTint
                                  : LeafiaColors.forestGreen,
                            ),
                            label: const Text('Pet-Safe'),
                            selected: _petSafeOnly,
                            selectedColor: LeafiaColors.sageTint,
                            backgroundColor: LeafiaColors.surfaceCard,
                            side: BorderSide(
                              color: _petSafeOnly
                                  ? LeafiaColors.forestGreen
                                  : LeafiaColors.outlineSubtle,
                            ),
                            labelStyle: LeafiaTypography.labelSm.copyWith(
                              color: _petSafeOnly
                                  ? LeafiaColors.onSageTint
                                  : LeafiaColors.onSurfaceCard,
                            ),
                            showCheckmark: false,
                            onSelected: (selected) {
                              HapticFeedback.selectionClick();
                              setState(() => _petSafeOnly = selected);
                            },
                          ),
                          const SizedBox(width: LeafiaSpacing.gutterSm),
                          if (spaces.isNotEmpty) ...[
                            FilterChip(
                              key: const ValueKey('filter-fits-my-space'),
                              avatar: Icon(
                                Icons.wb_sunny_outlined,
                                size: 16,
                                color: _fitsMySpaceOnly
                                    ? LeafiaColors.onSageTint
                                    : LeafiaColors.forestGreen,
                              ),
                              label: const Text('Fits My Space'),
                              selected: _fitsMySpaceOnly,
                              selectedColor: LeafiaColors.sageTint,
                              backgroundColor: LeafiaColors.surfaceCard,
                              side: BorderSide(
                                color: _fitsMySpaceOnly
                                    ? LeafiaColors.forestGreen
                                    : LeafiaColors.outlineSubtle,
                              ),
                              labelStyle: LeafiaTypography.labelSm.copyWith(
                                color: _fitsMySpaceOnly
                                    ? LeafiaColors.onSageTint
                                    : LeafiaColors.onSurfaceCard,
                              ),
                              showCheckmark: false,
                              onSelected: (selected) {
                                HapticFeedback.selectionClick();
                                setState(() {
                                  _fitsMySpaceOnly = selected;
                                  if (!selected) _selectedSpaceId = null;
                                });
                              },
                            ),
                            const SizedBox(width: LeafiaSpacing.gutterSm),
                          ],
                          for (final diff in PlantDifficulty.values) ...[
                            FilterChip(
                              key: ValueKey('filter-diff-${diff.name}'),
                              label: Text(diff.displayName),
                              selected: _difficultyFilter == diff,
                              selectedColor: LeafiaColors.sageTint,
                              backgroundColor: LeafiaColors.surfaceCard,
                              side: BorderSide(
                                color: _difficultyFilter == diff
                                    ? LeafiaColors.forestGreen
                                    : LeafiaColors.outlineSubtle,
                              ),
                              labelStyle: LeafiaTypography.labelSm.copyWith(
                                color: _difficultyFilter == diff
                                    ? LeafiaColors.onSageTint
                                    : LeafiaColors.onSurfaceCard,
                              ),
                              showCheckmark: false,
                              onSelected: (_) {
                                HapticFeedback.selectionClick();
                                setState(() {
                                  _difficultyFilter = _difficultyFilter == diff
                                      ? null
                                      : diff;
                                });
                              },
                            ),
                            const SizedBox(width: LeafiaSpacing.gutterSm),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: LeafiaSpacing.gutterSm),
                    // Light level filter pills
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final light in LightLevel.values) ...[
                            FilterChip(
                              key: ValueKey('filter-light-${light.name}'),
                              label: Text(light.displayName),
                              selected: _lightFilter == light,
                              selectedColor: LeafiaColors.waterTint,
                              backgroundColor: LeafiaColors.surfaceCard,
                              side: BorderSide(
                                color: _lightFilter == light
                                    ? LeafiaColors.waterBlueDeep
                                    : LeafiaColors.outlineSubtle,
                              ),
                              labelStyle: LeafiaTypography.labelSm.copyWith(
                                color: _lightFilter == light
                                    ? LeafiaColors.onWaterTint
                                    : LeafiaColors.onSurfaceSubtle,
                              ),
                              showCheckmark: false,
                              onSelected: (_) {
                                HapticFeedback.selectionClick();
                                setState(() {
                                  _lightFilter = _lightFilter == light
                                      ? null
                                      : light;
                                });
                              },
                            ),
                            const SizedBox(width: LeafiaSpacing.gutterSm),
                          ],
                        ],
                      ),
                    ),
                    // Specific Space sub-selector when Fits My Space is active
                    if (_fitsMySpaceOnly && spaces.length > 1) ...[
                      const SizedBox(height: LeafiaSpacing.gutterSm),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            ChoiceChip(
                              label: const Text('All My Spaces'),
                              selected: _selectedSpaceId == null,
                              selectedColor: LeafiaColors.sageTint,
                              backgroundColor: LeafiaColors.surfaceSubtle,
                              onSelected: (_) =>
                                  setState(() => _selectedSpaceId = null),
                            ),
                            const SizedBox(width: LeafiaSpacing.gutterSm),
                            for (final space in spaces) ...[
                              ChoiceChip(
                                label: Text(
                                  '${space.name} (${space.lightLevel.displayName})',
                                ),
                                selected: _selectedSpaceId == space.id,
                                selectedColor: LeafiaColors.sageTint,
                                backgroundColor: LeafiaColors.surfaceSubtle,
                                onSelected: (_) =>
                                    setState(() => _selectedSpaceId = space.id),
                              ),
                              const SizedBox(width: LeafiaSpacing.gutterSm),
                            ],
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: LeafiaSpacing.gutterMd),
                    Row(
                      children: [
                        Text(
                          '${results.length} species',
                          key: const ValueKey('encyclopedia-result-count'),
                          style: LeafiaTypography.tabular(
                            LeafiaTypography.labelSm,
                          ),
                        ),
                        const Spacer(),
                        if (_hasActiveFilters)
                          TextButton(
                            onPressed: _clearFilters,
                            child: Text(
                              'Reset filters',
                              style: LeafiaTypography.labelSm.copyWith(
                                color: LeafiaColors.forestGreen,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            if (results.isEmpty)
              SliverPadding(
                padding: const EdgeInsets.symmetric(
                  horizontal: LeafiaSpacing.pageMargin,
                ),
                sliver: SliverToBoxAdapter(
                  child: Container(
                    padding: const EdgeInsets.all(LeafiaSpacing.gutterXl),
                    decoration: BoxDecoration(
                      color: LeafiaColors.surfaceCard,
                      borderRadius: LeafiaRadii.borderXl,
                      boxShadow: LeafiaShadows.card,
                    ),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.search_off_rounded,
                          size: 36,
                          color: LeafiaColors.textMuted,
                        ),
                        const SizedBox(height: LeafiaSpacing.gutterSm),
                        const Text(
                          'No matching species found',
                          style: LeafiaTypography.titleMd,
                        ),
                        const SizedBox(height: LeafiaSpacing.gutterXs),
                        const Text(
                          'Try broadening your search or clearing light and safety filters.',
                          textAlign: TextAlign.center,
                          style: LeafiaTypography.bodySm,
                        ),
                        const SizedBox(height: LeafiaSpacing.gutterMd),
                        TactileButton.subtle(
                          label: 'Clear Filters',
                          compact: true,
                          onPressed: _clearFilters,
                        ),
                      ],
                    ),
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
                sliver: SliverList.separated(
                  itemCount: results.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: LeafiaSpacing.gutterMd),
                  itemBuilder: (context, index) {
                    final entry = results[index];
                    final isSaved = wishlistKeys.contains(entry.speciesKey);
                    final isQueuedCompare = _compareKeys.contains(
                      entry.speciesKey,
                    );
                    final matchingSpaces = spaces
                        .where(entry.fitsSpace)
                        .toList();

                    return _EncyclopediaCard(
                      key: ValueKey('species-card-${entry.speciesKey}'),
                      entry: entry,
                      isSavedToWishlist: isSaved,
                      isQueuedCompare: isQueuedCompare,
                      matchingSpaceCount: matchingSpaces.length,
                      onTap: () => context.push('/explore/${entry.speciesKey}'),
                      onToggleWishlist: () => _toggleWishlist(entry, isSaved),
                      onToggleCompare: () => _toggleCompare(entry.speciesKey),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _EncyclopediaCard extends StatelessWidget {
  const _EncyclopediaCard({
    super.key,
    required this.entry,
    required this.isSavedToWishlist,
    required this.isQueuedCompare,
    required this.matchingSpaceCount,
    required this.onTap,
    required this.onToggleWishlist,
    required this.onToggleCompare,
  });

  final PlantEncyclopediaEntry entry;
  final bool isSavedToWishlist;
  final bool isQueuedCompare;
  final int matchingSpaceCount;
  final VoidCallback onTap;
  final VoidCallback onToggleWishlist;
  final VoidCallback onToggleCompare;

  @override
  Widget build(BuildContext context) {
    final toxStyle = toxicityStyle(entry.toxicity.worstLevel);
    final safetyText = entry.petSafe
        ? 'Pet-Safe'
        : entry.toxicity.worstLevel == ToxicityLevel.mildIrritant
        ? 'Mild Irritant'
        : 'Toxic to Pets';

    return Material(
      color: LeafiaColors.surfaceCard,
      borderRadius: LeafiaRadii.borderXl,
      child: InkWell(
        onTap: onTap,
        borderRadius: LeafiaRadii.borderXl,
        child: Container(
          padding: const EdgeInsets.all(LeafiaSpacing.gutterLg),
          decoration: BoxDecoration(
            borderRadius: LeafiaRadii.borderXl,
            border: Border.all(
              color: isQueuedCompare
                  ? LeafiaColors.forestGreen
                  : LeafiaColors.outlineSubtle,
              width: isQueuedCompare ? 1.5 : 1.0,
            ),
            boxShadow: LeafiaShadows.card,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: LeafiaColors.sageTint,
                      borderRadius: LeafiaRadii.borderMd,
                    ),
                    child: const Icon(
                      Icons.eco_rounded,
                      color: LeafiaColors.forestGreen,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: LeafiaSpacing.gutterMd),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          entry.commonName,
                          style: LeafiaTypography.titleMd,
                        ),
                        Text(
                          '${entry.speciesName} • ${entry.family}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: LeafiaTypography.bodySm,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: isQueuedCompare
                        ? 'Remove from compare'
                        : 'Add to compare',
                    onPressed: onToggleCompare,
                    icon: Icon(
                      Icons.compare_arrows_rounded,
                      color: isQueuedCompare
                          ? LeafiaColors.forestGreen
                          : LeafiaColors.textMuted,
                    ),
                  ),
                  IconButton(
                    tooltip: isSavedToWishlist
                        ? 'Remove from Wishlist'
                        : 'Save to Wishlist',
                    onPressed: onToggleWishlist,
                    icon: Icon(
                      isSavedToWishlist
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      color: isSavedToWishlist
                          ? LeafiaColors.terracottaDeep
                          : LeafiaColors.textMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: LeafiaSpacing.gutterMd),
              Wrap(
                spacing: LeafiaSpacing.gutterSm,
                runSpacing: LeafiaSpacing.gutterXs,
                children: [
                  _MiniBadge(
                    icon: Icons.wb_sunny_outlined,
                    label: entry.recommendedLight.displayName,
                    bg: LeafiaColors.surfaceSubtle,
                    fg: LeafiaColors.onSurfaceSubtle,
                  ),
                  _MiniBadge(
                    icon: Icons.water_drop_outlined,
                    label: 'Every ${entry.defaultWateringDays}d',
                    bg: LeafiaColors.waterTint,
                    fg: LeafiaColors.onWaterTint,
                    tabular: true,
                  ),
                  _MiniBadge(
                    icon: Icons.signal_cellular_alt_rounded,
                    label: entry.difficulty.displayName,
                    bg: LeafiaColors.surfaceSubtle,
                    fg: LeafiaColors.onSurfaceSubtle,
                  ),
                  _MiniBadge(
                    icon: toxStyle.icon,
                    label: safetyText,
                    bg: toxStyle.bg,
                    fg: toxStyle.fg,
                  ),
                  if (matchingSpaceCount > 0)
                    _MiniBadge(
                      icon: Icons.check_rounded,
                      label: matchingSpaceCount == 1
                          ? 'Fits 1 space'
                          : 'Fits $matchingSpaceCount spaces',
                      bg: LeafiaColors.sageTint,
                      fg: LeafiaColors.onSageTint,
                      tabular: true,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniBadge extends StatelessWidget {
  const _MiniBadge({
    required this.icon,
    required this.label,
    required this.bg,
    required this.fg,
    this.tabular = false,
  });

  final IconData icon;
  final String label;
  final Color bg;
  final Color fg;
  final bool tabular;

  @override
  Widget build(BuildContext context) {
    final textStyle = (tabular
            ? LeafiaTypography.tabular(LeafiaTypography.labelSm)
            : LeafiaTypography.labelSm)
        .copyWith(color: fg);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: LeafiaSpacing.gutterSm,
        vertical: LeafiaSpacing.gutterXs,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: LeafiaRadii.borderFull,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: fg),
          const SizedBox(width: LeafiaSpacing.gutterXs),
          Text(label, style: textStyle),
        ],
      ),
    );
  }
}

class _CompareTrayBar extends StatelessWidget {
  const _CompareTrayBar({
    required this.compareKeys,
    required this.onCompare,
    required this.onClear,
  });

  final List<String> compareKeys;
  final VoidCallback onCompare;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final names = compareKeys
        .map((k) => PlantEncyclopedia.byKey(k)?.commonName ?? k)
        .join(' vs ');
    return Container(
      decoration: const BoxDecoration(
        color: LeafiaColors.surfaceCard,
        border: Border(top: BorderSide(color: LeafiaColors.outlineSubtle)),
        boxShadow: LeafiaShadows.navBar,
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
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      compareKeys.length == 2
                          ? 'Ready to compare (2/2)'
                          : 'Pick 1 more species (1/2)',
                      style: LeafiaTypography.tabular(LeafiaTypography.labelSm),
                    ),
                    Text(
                      names,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: LeafiaTypography.titleMd,
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Clear compare selection',
                onPressed: onClear,
                icon: const Icon(
                  Icons.close_rounded,
                  color: LeafiaColors.textMuted,
                ),
              ),
              TactileButton(
                label: 'Compare',
                icon: Icons.compare_arrows_rounded,
                compact: true,
                backgroundColor: LeafiaColors.forestGreen,
                foregroundColor: LeafiaColors.onForestGreen,
                lipColor: LeafiaColors.forestGreenLip,
                onPressed: onCompare,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
