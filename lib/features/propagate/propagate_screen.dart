import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/core/widgets/botanical_empty_medallion.dart';
import 'package:leafia/core/widgets/tactile_button.dart';
import 'package:leafia/data/db/app_database.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:leafia/data/providers/database_providers.dart';
import 'package:leafia/features/plant_passport/widgets/plant_photo_box.dart';
import 'package:leafia/features/plants/widgets/add_edit_plant_sheet.dart';
import 'package:leafia/features/propagate/widgets/add_edit_cutting_sheet.dart';
import 'package:leafia/features/propagate/widgets/cutting_card.dart';
import 'package:material_ui/material_ui.dart';

class PropagateScreen extends ConsumerStatefulWidget {
  const PropagateScreen({super.key});

  @override
  ConsumerState<PropagateScreen> createState() => _PropagateScreenState();
}

class _PropagateScreenState extends ConsumerState<PropagateScreen> {
  bool _showGraduated = false;

  bool _isMossOrPerlite(PropagationMedium medium) {
    return medium == PropagationMedium.sphagnumMoss ||
        medium == PropagationMedium.perlite ||
        medium == PropagationMedium.cocoPeat;
  }

  List<Propagation> _applyFilter(
    List<Propagation> cuttings,
    PropagationFilter filter,
  ) {
    return switch (filter) {
      PropagationFilter.all => cuttings,
      PropagationFilter.inWater =>
        cuttings.where((c) => c.medium == PropagationMedium.water).toList(),
      PropagationFilter.inMossOrPerlite =>
        cuttings.where((c) => _isMossOrPerlite(c.medium)).toList(),
      PropagationFilter.rooted =>
        cuttings.where((c) => c.stage == PropagationStage.rooted).toList(),
    };
  }

  Future<void> _handleRefreshWater(Propagation cutting) async {
    HapticFeedback.lightImpact();
    final now = ref.read(todayClockProvider)();
    await ref
        .read(propagationsDaoProvider)
        .refreshPropagationWater(cutting.id, now: now);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text('Refreshed water for ${cutting.name}')),
      );
  }

  Future<void> _handleSelectStage(
    Propagation cutting,
    PropagationStage stage,
  ) async {
    await ref
        .read(propagationsDaoProvider)
        .advanceStage(cutting.id, stage);
  }

  Future<void> _handleGraduateCutting(Propagation cutting) async {
    final plantId = await showAddEditPlantSheet(
      context,
      initialNickname: cutting.name,
      initialSpeciesName: cutting.speciesName,
      initialCoverPhotoPath: cutting.photoPath,
      initialNotes: cutting.notes,
    );
    if (plantId == null) return;

    await ref
        .read(propagationsDaoProvider)
        .advanceStage(cutting.id, PropagationStage.potted);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text('Moved ${cutting.name} to My Plants')),
      );
  }

  @override
  Widget build(BuildContext context) {
    final activeAsync = ref.watch(propagationsStreamProvider);
    final allAsync = ref.watch(allPropagationsStreamProvider);
    final selectedFilter = ref.watch(propagationFilterProvider);
    final now = ref.watch(todayClockProvider)();

    final activeCuttings = activeAsync.asData?.value ?? const <Propagation>[];
    final allCuttings = allAsync.asData?.value ?? const <Propagation>[];
    final graduatedCuttings = allCuttings
        .where((c) => c.stage == PropagationStage.potted)
        .toList();

    final inWaterCount = activeCuttings
        .where((c) => c.medium == PropagationMedium.water)
        .length;
    final inMossOrPerliteCount = activeCuttings
        .where((c) => _isMossOrPerlite(c.medium))
        .length;
    final rootedCount = activeCuttings
        .where((c) => c.stage == PropagationStage.rooted)
        .length;

    final palette = context.leafia;
    final filteredCuttings = _applyFilter(activeCuttings, selectedFilter);

    return ColoredBox(
      color: palette.canvas,
      child: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: LeafiaSpacing.maxContentWidth,
            ),
            child: CustomScrollView(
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
                    _PropagateHeader(
                      activeCount: activeCuttings.length,
                      onAddCutting: () => showAddEditCuttingSheet(context),
                    ),
                    const SizedBox(height: LeafiaSpacing.gutterMd),
                    _PropagationFilterBar(
                      selectedFilter: selectedFilter,
                      inWaterCount: inWaterCount,
                      inMossOrPerliteCount: inMossOrPerliteCount,
                      rootedCount: rootedCount,
                      onSelect: (filter) {
                        ref
                            .read(propagationFilterProvider.notifier)
                            .select(filter);
                      },
                    ),
                  ],
                ),
              ),
            ),
            if (activeAsync.isLoading && !activeAsync.hasValue)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: CircularProgressIndicator(
                    color: palette.forestGreen,
                  ),
                ),
              )
            else if (activeAsync.hasError && !activeAsync.hasValue)
              SliverPadding(
                padding: const EdgeInsets.symmetric(
                  horizontal: LeafiaSpacing.pageMargin,
                ),
                sliver: SliverToBoxAdapter(
                  child: Container(
                    padding: const EdgeInsets.all(LeafiaSpacing.gutterLg),
                    decoration: BoxDecoration(
                      color: palette.terracottaTint,
                      borderRadius: LeafiaRadii.borderLg,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Could not load your cuttings right now. Please try again.',
                          style: LeafiaTypography.bodyMd.copyWith(
                            color: palette.onTerracottaTint,
                          ),
                        ),
                        const SizedBox(height: LeafiaSpacing.gutterSm),
                        TactileButton.subtle(
                          label: 'Retry',
                          icon: Icons.refresh_rounded,
                          compact: true,
                          onPressed: () {
                            ref.invalidate(propagationsStreamProvider);
                            ref.invalidate(allPropagationsStreamProvider);
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else if (activeCuttings.isEmpty)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  LeafiaSpacing.pageMargin,
                  LeafiaSpacing.gutterXs,
                  LeafiaSpacing.pageMargin,
                  LeafiaSpacing.gutterLg,
                ),
                sliver: SliverToBoxAdapter(
                  child: _EmptyStationCard(
                    onStartCutting: () => showAddEditCuttingSheet(context),
                  ),
                ),
              )
            else if (filteredCuttings.isEmpty)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  LeafiaSpacing.pageMargin,
                  LeafiaSpacing.gutterXs,
                  LeafiaSpacing.pageMargin,
                  LeafiaSpacing.gutterLg,
                ),
                sliver: SliverToBoxAdapter(
                  child: _EmptyFilterCard(
                    onShowAll: () => ref
                        .read(propagationFilterProvider.notifier)
                        .select(PropagationFilter.all),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  LeafiaSpacing.pageMargin,
                  LeafiaSpacing.gutterXs,
                  LeafiaSpacing.pageMargin,
                  LeafiaSpacing.gutterLg,
                ),
                sliver: SliverList.separated(
                  itemCount: filteredCuttings.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: LeafiaSpacing.gutterMd),
                  itemBuilder: (context, index) {
                    final cutting = filteredCuttings[index];
                    return CuttingCard(
                      key: ValueKey('cutting-card-${cutting.id}'),
                      cutting: cutting,
                      now: now,
                      onEdit: () => showAddEditCuttingSheet(
                        context,
                        existingCutting: cutting,
                      ),
                      onSelectStage: (stage) =>
                          _handleSelectStage(cutting, stage),
                      onRefreshWater: () => _handleRefreshWater(cutting),
                      onGraduate: () => _handleGraduateCutting(cutting),
                    );
                  },
                ),
              ),
            if (graduatedCuttings.isNotEmpty)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  LeafiaSpacing.pageMargin,
                  0,
                  LeafiaSpacing.pageMargin,
                  LeafiaSpacing.gutterLg,
                ),
                sliver: SliverToBoxAdapter(
                  child: _GraduatedCuttingsSection(
                    cuttings: graduatedCuttings,
                    isExpanded: _showGraduated,
                    onToggle: () {
                      HapticFeedback.selectionClick();
                      setState(() => _showGraduated = !_showGraduated);
                    },
                    onEditCutting: (cutting) => showAddEditCuttingSheet(
                      context,
                      existingCutting: cutting,
                    ),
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
              sliver: SliverToBoxAdapter(child: _PropagationTipCard()),
            ),
          ],
        ),
          ),
        ),
      ),
    );
  }
}

class _PropagateHeader extends StatelessWidget {
  const _PropagateHeader({
    required this.activeCount,
    required this.onAddCutting,
  });

  final int activeCount;
  final VoidCallback onAddCutting;

  @override
  Widget build(BuildContext context) {
    final palette = context.leafia;
    final titleGroup = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Text(
            'Propagation Station',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: LeafiaTypography.headlineLgMobile.copyWith(
              color: palette.onCanvas,
            ),
          ),
        ),
        const SizedBox(width: LeafiaSpacing.gutterSm),
        Container(
          key: const ValueKey('active-cuttings-badge'),
          padding: const EdgeInsets.symmetric(
            horizontal: LeafiaSpacing.gutterSm,
            vertical: LeafiaSpacing.gutterXs,
          ),
          decoration: BoxDecoration(
            color: palette.sageTint,
            borderRadius: LeafiaRadii.borderFull,
          ),
          child: Text(
            '$activeCount Active',
            style: LeafiaTypography.tabular(
              LeafiaTypography.labelSm,
            ).copyWith(color: palette.onSageTint),
          ),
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
        children: [
          titleGroup,
          TactileButton(
            key: const ValueKey('new-cutting-button'),
            label: 'New Cutting',
            icon: Icons.add_rounded,
            compact: true,
            backgroundColor: palette.forestGreen,
            foregroundColor: palette.onForestGreen,
            lipColor: palette.forestGreenLip,
            onPressed: onAddCutting,
          ),
        ],
      ),
    );
  }
}

class _PropagationFilterBar extends StatelessWidget {
  const _PropagationFilterBar({
    required this.selectedFilter,
    required this.inWaterCount,
    required this.inMossOrPerliteCount,
    required this.rootedCount,
    required this.onSelect,
  });

  final PropagationFilter selectedFilter;
  final int inWaterCount;
  final int inMossOrPerliteCount;
  final int rootedCount;
  final ValueChanged<PropagationFilter> onSelect;

  @override
  Widget build(BuildContext context) {
    final items = <(PropagationFilter, String)>[
      (PropagationFilter.all, 'All'),
      (PropagationFilter.inWater, 'In Water ($inWaterCount)'),
      (
        PropagationFilter.inMossOrPerlite,
        'In Moss/Perlite ($inMossOrPerliteCount)',
      ),
      (PropagationFilter.rooted, 'Rooted ($rootedCount)'),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(width: LeafiaSpacing.gutterSm),
            _FilterPill(
              key: ValueKey('filter-pill-${items[i].$1.name}'),
              label: items[i].$2,
              selected: selectedFilter == items[i].$1,
              onTap: () => onSelect(items[i].$1),
            ),
          ],
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.leafia;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: LeafiaRadii.borderFull,
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            child: Center(
              widthFactor: 1.0,
              child: AnimatedContainer(
                duration: disableAnimations
                    ? Duration.zero
                    : LeafiaMotion.tapPressDuration,
                curve: LeafiaMotion.tapPressCurve,
                padding: const EdgeInsets.symmetric(
                  horizontal: LeafiaSpacing.gutterLg,
                  vertical: LeafiaSpacing.gutterSm,
                ),
                decoration: BoxDecoration(
                  color: selected ? palette.forestGreen : palette.surfaceCard,
                  borderRadius: LeafiaRadii.borderFull,
                  border: selected
                      ? null
                      : Border.all(color: palette.outlineSubtle),
                  boxShadow: selected ? const [] : palette.pillShadow,
                ),
                child: Text(
                  label,
                  style: LeafiaTypography.tabular(LeafiaTypography.labelLg)
                      .copyWith(
                        color: selected
                            ? palette.onForestGreen
                            : palette.onSurfaceSubtle,
                      ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyStationCard extends StatelessWidget {
  const _EmptyStationCard({required this.onStartCutting});

  final VoidCallback onStartCutting;

  @override
  Widget build(BuildContext context) {
    final palette = context.leafia;
    return Container(
      padding: const EdgeInsets.all(LeafiaSpacing.gutterXl),
      decoration: BoxDecoration(
        color: palette.surfaceCard,
        borderRadius: LeafiaRadii.borderXl,
        border: Border.all(color: palette.sageBorder),
        boxShadow: palette.cardShadow,
      ),
      child: Column(
        children: [
          const BotanicalEmptyMedallion(
            icon: Icons.content_cut_rounded,
            motif: BotanicalMedallionMotif.propagation,
            size: 68,
          ),
          const SizedBox(height: LeafiaSpacing.gutterMd),
          Text(
            'No active cuttings yet',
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
              'Track water tubes, moss boxes, and rooting milestones until your cuttings are ready to pot.',
              style: LeafiaTypography.bodyMd.copyWith(color: palette.textMuted),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: LeafiaSpacing.gutterLg),
          TactileButton(
            key: const ValueKey('start-cutting-empty-cta'),
            label: 'Start a Cutting',
            icon: Icons.add_rounded,
            backgroundColor: palette.forestGreen,
            foregroundColor: palette.onForestGreen,
            lipColor: palette.forestGreenLip,
            expand: true,
            onPressed: onStartCutting,
          ),
        ],
      ),
    );
  }
}

class _EmptyFilterCard extends StatelessWidget {
  const _EmptyFilterCard({required this.onShowAll});

  final VoidCallback onShowAll;

  @override
  Widget build(BuildContext context) {
    final palette = context.leafia;
    return Container(
      padding: const EdgeInsets.all(LeafiaSpacing.gutterXl),
      decoration: BoxDecoration(
        color: palette.surfaceCard,
        borderRadius: LeafiaRadii.borderXl,
        border: Border.all(color: palette.outlineSubtle),
        boxShadow: palette.cardShadow,
      ),
      child: Column(
        children: [
          Icon(
            Icons.filter_list_off_rounded,
            size: 32,
            color: palette.textMuted,
          ),
          const SizedBox(height: LeafiaSpacing.gutterSm),
          Text(
            'No cuttings match this filter',
            style: LeafiaTypography.titleMd.copyWith(
              color: palette.onSurfaceCard,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: LeafiaSpacing.gutterXs),
          Text(
            'Switch back to All to view your active propagation station.',
            style: LeafiaTypography.bodySm.copyWith(color: palette.textMuted),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: LeafiaSpacing.gutterMd),
          TactileButton.subtle(
            label: 'Show All Cuttings',
            compact: true,
            onPressed: onShowAll,
          ),
        ],
      ),
    );
  }
}

class _GraduatedCuttingsSection extends StatelessWidget {
  const _GraduatedCuttingsSection({
    required this.cuttings,
    required this.isExpanded,
    required this.onToggle,
    required this.onEditCutting,
  });

  final List<Propagation> cuttings;
  final bool isExpanded;
  final VoidCallback onToggle;
  final ValueChanged<Propagation> onEditCutting;

  @override
  Widget build(BuildContext context) {
    final palette = context.leafia;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final duration = disableAnimations
        ? Duration.zero
        : LeafiaMotion.accordionToggleDuration;

    return Container(
      decoration: BoxDecoration(
        color: palette.surfaceCard,
        borderRadius: LeafiaRadii.borderLg,
        border: Border.all(color: palette.outlineSubtle),
        boxShadow: palette.pillShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          children: [
          InkWell(
            key: const ValueKey('graduated-section-toggle'),
            onTap: onToggle,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: LeafiaSpacing.gutterLg,
                  vertical: LeafiaSpacing.gutterMd,
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.check_circle_rounded,
                      size: 18,
                      color: palette.successLeaf,
                    ),
                    const SizedBox(width: LeafiaSpacing.gutterSm),
                    Expanded(
                      child: Text(
                        'Graduated to My Plants (${cuttings.length})',
                        style: LeafiaTypography.tabular(
                          LeafiaTypography.labelLg,
                        ).copyWith(color: palette.onSurfaceCard),
                      ),
                    ),
                    AnimatedRotation(
                      turns: isExpanded ? 0.5 : 0.0,
                      duration: duration,
                      curve: LeafiaMotion.accordionToggleCurve,
                      child: Icon(
                        Icons.expand_more_rounded,
                        color: palette.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          AnimatedSize(
            duration: duration,
            curve: LeafiaMotion.accordionToggleCurve,
            alignment: Alignment.topCenter,
            child: isExpanded
                ? Container(
                    decoration: BoxDecoration(
                      border: Border(
                        top: BorderSide(color: palette.outlineSubtle),
                      ),
                    ),
                    padding: const EdgeInsets.fromLTRB(
                      LeafiaSpacing.gutterLg,
                      LeafiaSpacing.gutterSm,
                      LeafiaSpacing.gutterSm,
                      LeafiaSpacing.gutterMd,
                    ),
                    child: Column(
                      children: [
                        for (final cutting in cuttings)
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: LeafiaSpacing.gutterXs,
                            ),
                            child: Row(
                              children: [
                                ClipRRect(
                                  borderRadius: LeafiaRadii.borderSm,
                                  child: SizedBox(
                                    width: 40,
                                    height: 40,
                                    child: PlantPhotoBox(
                                      photoPath: cutting.photoPath,
                                      cacheWidth: 120,
                                      fallbackColor: palette.sageTint,
                                      fallbackIconColor: palette.forestGreen,
                                      fallbackIconSize: 20,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: LeafiaSpacing.gutterSm),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        cutting.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: LeafiaTypography.labelLg
                                            .copyWith(
                                              color: palette.onSurfaceCard,
                                            ),
                                      ),
                                      Text(
                                        '${cutting.medium.displayName} • Potted',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: LeafiaTypography.bodySm.copyWith(
                                          color: palette.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Edit ${cutting.name}',
                                  constraints: const BoxConstraints(
                                    minWidth: 48,
                                    minHeight: 48,
                                  ),
                                  onPressed: () => onEditCutting(cutting),
                                  icon: Icon(
                                    Icons.edit_outlined,
                                    size: 18,
                                    color: palette.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  )
                : const SizedBox.shrink(),
          ),
          ],
        ),
      ),
    );
  }
}

class _PropagationTipCard extends StatelessWidget {
  const _PropagationTipCard();

  @override
  Widget build(BuildContext context) {
    final palette = context.leafia;
    return Container(
      padding: const EdgeInsets.all(LeafiaSpacing.gutterLg),
      decoration: BoxDecoration(
        color: palette.sageTint,
        borderRadius: LeafiaRadii.borderLg,
        border: Border.all(color: palette.sageBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: palette.surfaceCard,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.tips_and_updates_outlined,
              size: 18,
              color: palette.forestGreen,
            ),
          ),
          const SizedBox(width: LeafiaSpacing.gutterMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Propagation Tip',
                  style: LeafiaTypography.labelLg.copyWith(
                    color: palette.onSageTint,
                  ),
                ),
                const SizedBox(height: LeafiaSpacing.gutterXs),
                Text(
                  'Refresh water cuttings every 5 days with room-temperature water and keep them in bright, indirect light until secondary roots reach 3–5 cm.',
                  style: LeafiaTypography.bodySm.copyWith(
                    color: palette.onSageTint,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
