import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:leafia/app/theme.dart';
import 'package:leafia/core/widgets/tactile_button.dart';
import 'package:leafia/data/db/daos/recipes_dao.dart';
import 'package:leafia/data/providers/database_providers.dart';
import 'package:leafia/features/recipes/widgets/feeding_log_card.dart';
import 'package:leafia/features/recipes/widgets/fertilizer_card.dart';
import 'package:leafia/features/recipes/widgets/fertilizer_editor_sheet.dart';
import 'package:leafia/features/recipes/widgets/soil_mix_card.dart';
import 'package:leafia/features/recipes/widgets/soil_mix_editor_sheet.dart';
import 'package:leafia/features/settings/settings_screen.dart';
import 'package:material_ui/material_ui.dart';

class RecipesScreen extends ConsumerWidget {
  const RecipesScreen({super.key});

  void _openSettings(BuildContext context) {
    HapticFeedback.selectionClick();
    if (GoRouter.maybeOf(context) != null) {
      context.push('/settings');
    } else {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const SettingsScreen(),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedTab = ref.watch(recipesTabProvider);
    final mixesAsync = ref.watch(soilMixesStreamProvider);
    final fertilizersAsync = ref.watch(fertilizerSummariesStreamProvider);
    final feedingLogsAsync = ref.watch(recentFeedingLogsStreamProvider);
    final now = ref.watch(todayClockProvider)();

    final feedingLogs =
        feedingLogsAsync.asData?.value ?? const <FeedingLogEntry>[];

    return ColoredBox(
      color: LeafiaColors.creamCanvas,
      child: SafeArea(
        bottom: false,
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
                    _RecipesHeader(
                      onSettingsTap: () => _openSettings(context),
                    ),
                    const SizedBox(height: LeafiaSpacing.gutterMd),
                    _RecipesSegmentedToggle(
                      selected: selectedTab,
                      onChanged: (tab) {
                        HapticFeedback.selectionClick();
                        ref.read(recipesTabProvider.notifier).select(tab);
                      },
                    ),
                    const SizedBox(height: LeafiaSpacing.gutterLg),
                    if (selectedTab == RecipesTab.soilMixes)
                      TactileButton(
                        key: const ValueKey('new-soil-recipe-button'),
                        label: 'New Soil Recipe',
                        icon: Icons.add_rounded,
                        backgroundColor: LeafiaColors.forestGreen,
                        foregroundColor: LeafiaColors.onForestGreen,
                        lipColor: LeafiaColors.forestGreenLip,
                        expand: true,
                        onPressed: () => showSoilMixEditorSheet(context),
                      )
                    else
                      TactileButton(
                        key: const ValueKey('new-fertilizer-button'),
                        label: 'New Fertilizer',
                        icon: Icons.add_rounded,
                        backgroundColor: LeafiaColors.forestGreen,
                        foregroundColor: LeafiaColors.onForestGreen,
                        lipColor: LeafiaColors.forestGreenLip,
                        expand: true,
                        onPressed: () => showFertilizerEditorSheet(context),
                      ),
                  ],
                ),
              ),
            ),
            if (selectedTab == RecipesTab.soilMixes)
              ..._buildSoilMixesSlivers(
                context: context,
                ref: ref,
                mixesAsync: mixesAsync,
                feedingLogs: feedingLogs,
                now: now,
              )
            else
              ..._buildFertilizersSlivers(
                context: context,
                fertilizersAsync: fertilizersAsync,
                feedingLogs: feedingLogs,
                now: now,
              ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildSoilMixesSlivers({
    required BuildContext context,
    required WidgetRef ref,
    required AsyncValue<List<SoilMixWithIngredients>> mixesAsync,
    required List<FeedingLogEntry> feedingLogs,
    required DateTime now,
  }) {
    return [
      if (mixesAsync.isLoading && !mixesAsync.hasValue)
        const SliverPadding(
          padding: EdgeInsets.symmetric(vertical: LeafiaSpacing.section),
          sliver: SliverToBoxAdapter(
            child: Center(
              child: CircularProgressIndicator(
                color: LeafiaColors.forestGreen,
              ),
            ),
          ),
        )
      else if (mixesAsync.hasError && !mixesAsync.hasValue)
        SliverPadding(
          padding: const EdgeInsets.symmetric(
            horizontal: LeafiaSpacing.pageMargin,
          ),
          sliver: SliverToBoxAdapter(
            child: _ErrorStateCard(
              message: 'Unable to load soil mixes: ${mixesAsync.error}',
            ),
          ),
        )
      else ...[
        if ((mixesAsync.asData?.value ?? const []).isEmpty)
          SliverPadding(
            padding: const EdgeInsets.symmetric(
              horizontal: LeafiaSpacing.pageMargin,
            ),
            sliver: SliverToBoxAdapter(
              child: _EmptyRecipesCard(
                icon: Icons.layers_outlined,
                title: 'No soil mixes saved yet',
                subtitle:
                    'Craft a custom potting blend with exact 100% ingredient ratios to assign across your plants.',
                actionLabel: 'Create First Mix',
                onAction: () => showSoilMixEditorSheet(context),
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.symmetric(
              horizontal: LeafiaSpacing.pageMargin,
            ),
            sliver: SliverList.separated(
              itemCount: mixesAsync.asData!.value.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(height: LeafiaSpacing.gutterMd),
              itemBuilder: (context, index) {
                final item = mixesAsync.asData!.value[index];
                return SoilMixCard(
                  key: ValueKey('soil-mix-card-${item.mix.id}'),
                  item: item,
                  onEdit: () => showSoilMixEditorSheet(
                    context,
                    existingMix: item,
                  ),
                );
              },
            ),
          ),
      ],
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(
          LeafiaSpacing.pageMargin,
          LeafiaSpacing.gutterLg,
          LeafiaSpacing.pageMargin,
          LeafiaSpacing.section,
        ),
        sliver: SliverToBoxAdapter(
          child: FeedingLogCard(
            key: const ValueKey('soil-mixes-feeding-preview'),
            entries: feedingLogs,
            now: now,
            compact: true,
            onViewAll: () {
              HapticFeedback.selectionClick();
              ref
                  .read(recipesTabProvider.notifier)
                  .select(RecipesTab.fertilizers);
            },
          ),
        ),
      ),
    ];
  }

  List<Widget> _buildFertilizersSlivers({
    required BuildContext context,
    required AsyncValue<List<FertilizerSummary>> fertilizersAsync,
    required List<FeedingLogEntry> feedingLogs,
    required DateTime now,
  }) {
    return [
      if (fertilizersAsync.isLoading && !fertilizersAsync.hasValue)
        const SliverPadding(
          padding: EdgeInsets.symmetric(vertical: LeafiaSpacing.section),
          sliver: SliverToBoxAdapter(
            child: Center(
              child: CircularProgressIndicator(
                color: LeafiaColors.forestGreen,
              ),
            ),
          ),
        )
      else if (fertilizersAsync.hasError && !fertilizersAsync.hasValue)
        SliverPadding(
          padding: const EdgeInsets.symmetric(
            horizontal: LeafiaSpacing.pageMargin,
          ),
          sliver: SliverToBoxAdapter(
            child: _ErrorStateCard(
              message: 'Unable to load fertilizers: ${fertilizersAsync.error}',
            ),
          ),
        )
      else ...[
        if ((fertilizersAsync.asData?.value ?? const []).isEmpty)
          SliverPadding(
            padding: const EdgeInsets.symmetric(
              horizontal: LeafiaSpacing.pageMargin,
            ),
            sliver: SliverToBoxAdapter(
              child: _EmptyRecipesCard(
                icon: Icons.science_outlined,
                title: 'No fertilizers saved yet',
                subtitle:
                    'Add your liquid feeds, granules, or organic boosters with NPK ratios and default dilutions.',
                actionLabel: 'Add First Fertilizer',
                onAction: () => showFertilizerEditorSheet(context),
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.symmetric(
              horizontal: LeafiaSpacing.pageMargin,
            ),
            sliver: SliverList.separated(
              itemCount: fertilizersAsync.asData!.value.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(height: LeafiaSpacing.gutterMd),
              itemBuilder: (context, index) {
                final summary = fertilizersAsync.asData!.value[index];
                return FertilizerCard(
                  key: ValueKey('fertilizer-card-${summary.fertilizer.id}'),
                  summary: summary,
                  now: now,
                  onEdit: () => showFertilizerEditorSheet(
                    context,
                    existingFertilizer: summary.fertilizer,
                  ),
                );
              },
            ),
          ),
      ],
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(
          LeafiaSpacing.pageMargin,
          LeafiaSpacing.gutterLg,
          LeafiaSpacing.pageMargin,
          LeafiaSpacing.section,
        ),
        sliver: SliverToBoxAdapter(
          child: FeedingLogCard(
            key: const ValueKey('fertilizers-feeding-log'),
            entries: feedingLogs,
            now: now,
            compact: false,
          ),
        ),
      ),
    ];
  }
}

class _RecipesHeader extends StatelessWidget {
  const _RecipesHeader({required this.onSettingsTap});

  final VoidCallback onSettingsTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(
          child: Text(
            'Mixes & Nutrition',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: LeafiaTypography.headlineLgMobile,
          ),
        ),
        const SizedBox(width: LeafiaSpacing.gutterSm),
        Semantics(
          button: true,
          label: 'Settings',
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              key: const ValueKey('recipes-settings-button'),
              customBorder: const CircleBorder(),
              onTap: onSettingsTap,
              child: SizedBox(
                width: 48,
                height: 48,
                child: Center(
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: LeafiaColors.surfaceCard,
                      shape: BoxShape.circle,
                      border: Border.all(color: LeafiaColors.outlineSubtle),
                      boxShadow: LeafiaShadows.pill,
                    ),
                    child: const Icon(
                      Icons.settings_outlined,
                      size: 20,
                      color: LeafiaColors.forestGreen,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _RecipesSegmentedToggle extends StatelessWidget {
  const _RecipesSegmentedToggle({
    required this.selected,
    required this.onChanged,
  });

  final RecipesTab selected;
  final ValueChanged<RecipesTab> onChanged;

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    return Container(
      padding: const EdgeInsets.all(LeafiaSpacing.gutterXs),
      decoration: BoxDecoration(
        color: LeafiaColors.surfaceSubtle,
        borderRadius: LeafiaRadii.borderFull,
        border: Border.all(color: LeafiaColors.outlineSubtle),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SegmentOption(
              key: const ValueKey('recipes-tab-soil-mixes'),
              label: 'Soil Mixes',
              icon: Icons.layers_outlined,
              isSelected: selected == RecipesTab.soilMixes,
              disableAnimations: disableAnimations,
              onTap: () => onChanged(RecipesTab.soilMixes),
            ),
          ),
          const SizedBox(width: LeafiaSpacing.gutterXs),
          Expanded(
            child: _SegmentOption(
              key: const ValueKey('recipes-tab-fertilizers'),
              label: 'Fertilizers',
              icon: Icons.science_outlined,
              isSelected: selected == RecipesTab.fertilizers,
              disableAnimations: disableAnimations,
              onTap: () => onChanged(RecipesTab.fertilizers),
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentOption extends StatelessWidget {
  const _SegmentOption({
    super.key,
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.disableAnimations,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool isSelected;
  final bool disableAnimations;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: LeafiaRadii.borderFull,
          onTap: onTap,
          child: AnimatedContainer(
            duration: disableAnimations
                ? Duration.zero
                : LeafiaMotion.tapPressDuration,
            curve: LeafiaMotion.tapPressCurve,
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(
              horizontal: LeafiaSpacing.gutterMd,
              vertical: LeafiaSpacing.gutterSm,
            ),
            decoration: BoxDecoration(
              color: isSelected
                  ? LeafiaColors.surfaceCard
                  : Colors.transparent,
              borderRadius: LeafiaRadii.borderFull,
              boxShadow: isSelected ? LeafiaShadows.pill : const [],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 18,
                  color: isSelected
                      ? LeafiaColors.forestGreen
                      : LeafiaColors.textMuted,
                ),
                const SizedBox(width: LeafiaSpacing.gutterXs),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: LeafiaTypography.labelLg.copyWith(
                      color: isSelected
                          ? LeafiaColors.forestGreen
                          : LeafiaColors.textMuted,
                    ),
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

class _EmptyRecipesCard extends StatelessWidget {
  const _EmptyRecipesCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.actionLabel,
    required this.onAction,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(LeafiaSpacing.gutterXl),
      decoration: BoxDecoration(
        color: LeafiaColors.surfaceCard,
        borderRadius: LeafiaRadii.borderXl,
        border: Border.all(color: LeafiaColors.outlineSubtle),
        boxShadow: LeafiaShadows.card,
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
              color: LeafiaColors.sageTint,
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              size: 28,
              color: LeafiaColors.forestGreen,
            ),
          ),
          const SizedBox(height: LeafiaSpacing.gutterMd),
          Text(
            title,
            style: LeafiaTypography.headlineMd,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: LeafiaSpacing.gutterXs),
          Text(
            subtitle,
            style: LeafiaTypography.bodyMd,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: LeafiaSpacing.gutterLg),
          TactileButton.subtle(
            label: actionLabel,
            icon: Icons.add_rounded,
            onPressed: onAction,
          ),
        ],
      ),
    );
  }
}

class _ErrorStateCard extends StatelessWidget {
  const _ErrorStateCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(LeafiaSpacing.gutterLg),
      decoration: BoxDecoration(
        color: LeafiaColors.terracottaTint,
        borderRadius: LeafiaRadii.borderLg,
      ),
      child: Text(
        message,
        style: LeafiaTypography.bodyMd.copyWith(
          color: LeafiaColors.onTerracottaTint,
        ),
      ),
    );
  }
}
