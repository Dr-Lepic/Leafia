import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/core/widgets/tactile_button.dart';
import 'package:leafia/data/db/enums.dart';
import 'package:leafia/data/seed/plant_encyclopedia.dart';
import 'package:leafia/features/explore/widgets/toxicity_breakdown_card.dart';
import 'package:leafia/features/plant_passport/widgets/plant_photo_box.dart';
import 'package:leafia/features/plants/widgets/add_edit_plant_sheet.dart';
import 'package:material_ui/material_ui.dart';

/// Side-by-Side 2-species comparison view (`/explore/compare`).
class SpeciesCompareScreen extends StatefulWidget {
  const SpeciesCompareScreen({
    super.key,
    this.initialFirstKey,
    this.initialSecondKey,
  });

  final String? initialFirstKey;
  final String? initialSecondKey;

  @override
  State<SpeciesCompareScreen> createState() => _SpeciesCompareScreenState();
}

class _SpeciesCompareScreenState extends State<SpeciesCompareScreen> {
  late PlantEncyclopediaEntry _first;
  late PlantEncyclopediaEntry _second;

  @override
  void initState() {
    super.initState();
    _first =
        PlantEncyclopedia.byKey(widget.initialFirstKey) ??
        PlantEncyclopedia.all.first;
    final candidateSecond = PlantEncyclopedia.byKey(widget.initialSecondKey);
    if (candidateSecond != null &&
        candidateSecond.speciesKey != _first.speciesKey) {
      _second = candidateSecond;
    } else {
      _second = PlantEncyclopedia.all.firstWhere(
        (e) => e.speciesKey != _first.speciesKey,
        orElse: () => PlantEncyclopedia.all[1],
      );
    }
  }

  Future<void> _pickSpecies({required bool isFirst}) async {
    final selected = await showModalBottomSheet<PlantEncyclopediaEntry>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _SpeciesPickerSheet(
        title: isFirst ? 'Choose First Plant' : 'Choose Second Plant',
        selectedKey: isFirst ? _first.speciesKey : _second.speciesKey,
      ),
    );
    if (selected == null || !mounted) return;
    HapticFeedback.selectionClick();
    setState(() {
      if (isFirst) {
        _first = selected;
      } else {
        _second = selected;
      }
    });
  }

  void _swapSpecies() {
    HapticFeedback.selectionClick();
    setState(() {
      final tmp = _first;
      _first = _second;
      _second = tmp;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.leafia.canvas,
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
                        const SizedBox(width: LeafiaSpacing.gutterXs),
                        const Expanded(
                          child: Text(
                            'Compare Plants',
                            style: LeafiaTypography.headlineLgMobile,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Swap plants',
                          onPressed: _swapSpecies,
                          icon: Icon(
                            Icons.swap_horiz_rounded,
                            color: context.leafia.forestGreen,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: LeafiaSpacing.gutterMd),

                    // 2-Column Species Selector Header
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: _CompareSelectorCard(
                              key: const ValueKey('compare-slot-a'),
                              slotLabel: 'Plant A',
                              entry: _first,
                              onTap: () => _pickSpecies(isFirst: true),
                            ),
                          ),
                          const SizedBox(width: LeafiaSpacing.gutterMd),
                          Expanded(
                            child: _CompareSelectorCard(
                              key: const ValueKey('compare-slot-b'),
                              slotLabel: 'Plant B',
                              entry: _second,
                              onTap: () => _pickSpecies(isFirst: false),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: LeafiaSpacing.gutterLg),

                    // Comparison Table Card
                    Container(
                      decoration: BoxDecoration(
                        color: context.leafia.surfaceCard,
                        borderRadius: LeafiaRadii.borderXl,
                        boxShadow: context.leafia.cardShadow,
                      ),
                      child: Column(
                        children: [
                          _CompareRow(
                            label: 'Light',
                            icon: Icons.wb_sunny_outlined,
                            leftValue: _first.recommendedLight.displayName,
                            leftSub: _first.luxRange.format(
                              ' lux',
                              commaFormat: true,
                            ),
                            rightValue: _second.recommendedLight.displayName,
                            rightSub: _second.luxRange.format(
                              ' lux',
                              commaFormat: true,
                            ),
                          ),
                          _CompareRow(
                            label: 'Watering',
                            icon: Icons.water_drop_outlined,
                            leftValue: 'Every ${_first.defaultWateringDays}d',
                            leftSub: _first.defaultWateringMethod.displayName,
                            rightValue: 'Every ${_second.defaultWateringDays}d',
                            rightSub: _second.defaultWateringMethod.displayName,
                          ),
                          _CompareRow(
                            label: 'Humidity',
                            icon: Icons.water_outlined,
                            leftValue: _first.humidityRangePercent.format('%'),
                            rightValue: _second.humidityRangePercent.format(
                              '%',
                            ),
                          ),
                          _CompareRow(
                            label: 'Temperature',
                            icon: Icons.thermostat_rounded,
                            leftValue: _first.tempRangeC.format('°C'),
                            rightValue: _second.tempRangeC.format('°C'),
                          ),
                          _CompareRow(
                            label: 'Difficulty',
                            icon: Icons.signal_cellular_alt_rounded,
                            leftValue: _first.difficulty.displayName,
                            leftSub: '${_first.growthRate.displayName} growth',
                            rightValue: _second.difficulty.displayName,
                            rightSub:
                                '${_second.growthRate.displayName} growth',
                          ),
                          _CompareToxicityRow(
                            first: _first.toxicity,
                            second: _second.toxicity,
                          ),
                          _CompareRow(
                            label: 'Soil & pH',
                            icon: Icons.science_outlined,
                            leftValue: _first.soilPhRange.format(' pH'),
                            leftSub: _first.recommendedSoilMixType,
                            rightValue: _second.soilPhRange.format(' pH'),
                            rightSub: _second.recommendedSoilMixType,
                          ),
                          _CompareRow(
                            label: 'Starter Pot',
                            icon: Icons.yard_outlined,
                            leftValue:
                                '${_first.defaultPotMaterial.displayName} ${_first.defaultPotSizeInches.toStringAsFixed(0)} in',
                            rightValue:
                                '${_second.defaultPotMaterial.displayName} ${_second.defaultPotSizeInches.toStringAsFixed(0)} in',
                            isLast: true,
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: LeafiaSpacing.gutterLg),

                    // Quick Action Row
                    Row(
                      children: [
                        Expanded(
                          child: TactileButton.subtle(
                            label: 'Add Plant A',
                            icon: Icons.add_rounded,
                            expand: true,
                            onPressed: () => showAddEditPlantSheet(
                              context,
                              initialEncyclopediaEntry: _first,
                            ),
                          ),
                        ),
                        const SizedBox(width: LeafiaSpacing.gutterMd),
                        Expanded(
                          child: TactileButton(
                            label: 'Add Plant B',
                            icon: Icons.add_rounded,
                            backgroundColor: context.leafia.forestGreen,
                            foregroundColor: context.leafia.onForestGreen,
                            lipColor: context.leafia.forestGreenLip,
                            expand: true,
                            onPressed: () => showAddEditPlantSheet(
                              context,
                              initialEncyclopediaEntry: _second,
                            ),
                          ),
                        ),
                      ],
                    ),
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

class _CompareSelectorCard extends StatelessWidget {
  const _CompareSelectorCard({
    super.key,
    required this.slotLabel,
    required this.entry,
    required this.onTap,
  });

  final String slotLabel;
  final PlantEncyclopediaEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.leafia.surfaceCard,
      borderRadius: LeafiaRadii.borderXl,
      child: InkWell(
        onTap: onTap,
        borderRadius: LeafiaRadii.borderXl,
        child: Container(
          padding: const EdgeInsets.all(LeafiaSpacing.gutterMd),
          decoration: BoxDecoration(
            borderRadius: LeafiaRadii.borderXl,
            border: Border.all(color: context.leafia.sageBorder),
            boxShadow: context.leafia.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    slotLabel,
                    style: LeafiaTypography.labelSm.copyWith(
                      color: context.leafia.forestGreen,
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.unfold_more_rounded,
                    size: 18,
                    color: context.leafia.forestGreen,
                  ),
                ],
              ),
              const SizedBox(height: LeafiaSpacing.gutterSm),
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: context.leafia.sageTint,
                      borderRadius: LeafiaRadii.borderMd,
                      border: Border.all(color: context.leafia.outlineSubtle),
                    ),
                    child: ClipRRect(
                      borderRadius: LeafiaRadii.borderMd,
                      child: SpeciesReferencePhoto(
                        assetPath: entry.referencePhotoAsset,
                        cacheWidth: 132,
                        fallbackIconSize: 20,
                      ),
                    ),
                  ),
                  const SizedBox(width: LeafiaSpacing.gutterSm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          entry.commonName,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: LeafiaTypography.titleMd,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          entry.speciesName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: LeafiaTypography.bodySm,
                        ),
                      ],
                    ),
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

class _CompareRow extends StatelessWidget {
  const _CompareRow({
    required this.label,
    required this.icon,
    required this.leftValue,
    required this.rightValue,
    this.leftSub,
    this.rightSub,
    this.isLast = false,
  });

  final String label;
  final IconData icon;
  final String leftValue;
  final String rightValue;
  final String? leftSub;
  final String? rightSub;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(LeafiaSpacing.gutterMd),
      decoration: BoxDecoration(
        border: isLast
            ? null
            : Border(
                bottom: BorderSide(color: context.leafia.outlineSubtle),
              ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: context.leafia.forestGreen),
              const SizedBox(width: LeafiaSpacing.gutterXs),
              Text(label, style: LeafiaTypography.labelSm),
            ],
          ),
          const SizedBox(height: LeafiaSpacing.gutterSm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      leftValue,
                      style: LeafiaTypography.tabular(LeafiaTypography.labelLg),
                    ),
                    if (leftSub != null)
                      Text(
                        leftSub!,
                        style: LeafiaTypography.tabular(
                          LeafiaTypography.bodySm,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: LeafiaSpacing.gutterMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      rightValue,
                      style: LeafiaTypography.tabular(LeafiaTypography.labelLg),
                    ),
                    if (rightSub != null)
                      Text(
                        rightSub!,
                        style: LeafiaTypography.tabular(
                          LeafiaTypography.bodySm,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CompareToxicityRow extends StatelessWidget {
  const _CompareToxicityRow({required this.first, required this.second});

  final PlantToxicityProfile first;
  final PlantToxicityProfile second;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(LeafiaSpacing.gutterMd),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: context.leafia.outlineSubtle)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.pets_rounded,
                size: 15,
                color: context.leafia.forestGreen,
              ),
              SizedBox(width: LeafiaSpacing.gutterXs),
              Text(
                'Pet & Human Safety',
                style: LeafiaTypography.labelSm,
              ),
            ],
          ),
          const SizedBox(height: LeafiaSpacing.gutterSm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _SafetySummaryColumn(profile: first)),
              const SizedBox(width: LeafiaSpacing.gutterMd),
              Expanded(child: _SafetySummaryColumn(profile: second)),
            ],
          ),
        ],
      ),
    );
  }
}

class _SafetySummaryColumn extends StatelessWidget {
  const _SafetySummaryColumn({required this.profile});

  final PlantToxicityProfile profile;

  @override
  Widget build(BuildContext context) {
    Widget line(String audience, ToxicityLevel level) {
      final style = toxicityStyle(level, context.leafia);
      return Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Row(
          children: [
            Text('$audience: ', style: LeafiaTypography.bodySm),
            Flexible(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: style.bg,
                  borderRadius: LeafiaRadii.borderFull,
                ),
                child: Text(
                  level.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: LeafiaTypography.labelSm.copyWith(color: style.fg),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        line('Cats', profile.cats),
        line('Dogs', profile.dogs),
        line('Humans', profile.humans),
      ],
    );
  }
}

class _SpeciesPickerSheet extends StatefulWidget {
  const _SpeciesPickerSheet({
    required this.title,
    required this.selectedKey,
  });

  final String title;
  final String selectedKey;

  @override
  State<_SpeciesPickerSheet> createState() => _SpeciesPickerSheetState();
}

class _SpeciesPickerSheetState extends State<_SpeciesPickerSheet> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final matches = PlantEncyclopedia.filter(query: _query);
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.85,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(LeafiaRadii.xl),
        ),
        child: Container(
          color: context.leafia.canvas,
          child: SafeArea(
            top: false,
            child: Column(
              children: [
                const SizedBox(height: LeafiaSpacing.gutterSm),
                Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: context.leafia.outlineSubtle,
                    borderRadius: LeafiaRadii.borderFull,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    LeafiaSpacing.pageMargin,
                    LeafiaSpacing.gutterSm,
                    LeafiaSpacing.gutterSm,
                    LeafiaSpacing.gutterSm,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          widget.title,
                          style: LeafiaTypography.headlineMd,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Close',
                        onPressed: () => Navigator.of(context).pop(),
                        icon: Icon(
                          Icons.close_rounded,
                          color: context.leafia.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: LeafiaSpacing.pageMargin,
                  ),
                  child: TextField(
                    key: const ValueKey('compare-picker-search'),
                    controller: _searchController,
                    onChanged: (v) => setState(() => _query = v),
                    decoration: InputDecoration(
                      hintText: 'Search 90+ species...',
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        color: context.leafia.forestGreen,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: LeafiaSpacing.gutterSm),
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(
                      LeafiaSpacing.pageMargin,
                      LeafiaSpacing.gutterXs,
                      LeafiaSpacing.pageMargin,
                      LeafiaSpacing.section,
                    ),
                    itemCount: matches.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: LeafiaSpacing.gutterSm),
                    itemBuilder: (context, index) {
                      final entry = matches[index];
                      final selected = entry.speciesKey == widget.selectedKey;
                      return Material(
                        color: selected
                            ? context.leafia.sageTint
                            : context.leafia.surfaceCard,
                        borderRadius: LeafiaRadii.borderMd,
                        child: InkWell(
                          onTap: () => Navigator.of(context).pop(entry),
                          borderRadius: LeafiaRadii.borderMd,
                          child: Padding(
                            padding: const EdgeInsets.all(
                              LeafiaSpacing.gutterMd,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: context.leafia.sageTint,
                                    borderRadius: LeafiaRadii.borderMd,
                                    border: Border.all(
                                      color: context.leafia.outlineSubtle,
                                    ),
                                  ),
                                  child: ClipRRect(
                                    borderRadius: LeafiaRadii.borderMd,
                                    child: SpeciesReferencePhoto(
                                      assetPath: entry.referencePhotoAsset,
                                      cacheWidth: 132,
                                      fallbackIconSize: 20,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: LeafiaSpacing.gutterMd),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        entry.commonName,
                                        style: LeafiaTypography.titleMd,
                                      ),
                                      Text(
                                        entry.speciesName,
                                        style: LeafiaTypography.bodySm,
                                      ),
                                    ],
                                  ),
                                ),
                                if (selected)
                                  Icon(
                                    Icons.check_circle_rounded,
                                    color: context.leafia.forestGreen,
                                  ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
